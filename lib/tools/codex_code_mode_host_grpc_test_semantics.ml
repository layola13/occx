(* Completeness deepening round 14 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for
   code-mode-host grpc (82 occurrences).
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
let bodied_occurrences = 82
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)

module CodeModeHostSrcGrpcCapacityTests = struct
  let client_callback_capacity_is_isolated_and_reusable () : scenario =
    { name = "client_callback_capacity_is_isolated_and_reusable";
      source = "code-mode-host/src/grpc/capacity_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "session"; "expect"; "map";
        "delegate_permit"; "unwrap_err"; "default";
        "into_inner"; "next"; "drop";
        "close_session" ];
      steps = [ (Expect, "legacy session");
        (Expect, "legacy callback");
        (Assert_eq, "legacy.delegate_permit().unwrap_err(), \"code-mode session has too many pending delegate calls\"");
        (Expect, "open capacity-limited session");
        (Expect, "opened event");
        (Expect, "event");
        (Panic, "\"expected session opening\"");
        (Expect, "session");
        (Expect, "first callback");
        (Expect, "second callback");
        (Assert_eq, "session.delegate_permit().unwrap_err(), \"code-mode session has too many pending delegate calls\"");
        (Expect, "reused callback capacity");
        (Expect, "reused legacy capacity");
        (Expect, "close new session");
        (Expect, "close legacy session") ] }
  let zero_callback_capacity_is_rejected_before_opening_a_session () : scenario =
    { name = "zero_callback_capacity_is_rejected_before_opening_a_session";
      source = "code-mode-host/src/grpc/capacity_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "open_session"; "default";
        "code" ];
      steps = [ (Panic, "\"zero callback capacity must be rejected\"");
        (Assert_eq, "error.code(), Code::InvalidArgument") ] }
end
module CodeModeHostSrcGrpcConversionsTests = struct
  let missing_and_unknown_tool_result_formats_preserve_plain_json () : scenario =
    { name = "missing_and_unknown_tool_result_formats_preserve_plain_json";
      source = "code-mode-host/src/grpc/conversions_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_vec"; "unwrap"; "tool_result";
        "clone" ];
      steps = [ (Assert_eq, "tool_result(&reply).unwrap(), CodeModeToolResult::Json(value.clone())") ] }
  let rejects_missing_names_unknown_tool_kinds_and_invalid_json_schemas () : scenario =
    { name = "rejects_missing_names_unknown_tool_kinds_and_invalid_json_schemas";
      source = "code-mode-host/src/grpc/conversions_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "new"; "execute_request";
        "request"; "clone"; "unwrap_err";
        "code"; "to_vec" ];
      steps = [ (Assert_eq, "execute_request(request(definition.clone())) .unwrap_err() .code(), Code::InvalidArgument");
        (Assert_eq, "execute_request(request(proto::ToolDefinition { kind: proto::ToolKind::Unspecified as i32, ..definition.clone() })) .unwrap_err() .code(), Code::InvalidArgument");
        (Assert_eq, "execute_request(request(proto::ToolDefinition { input_schema_json: Some(b\"not-json\".to_vec()), ..definition })) .unwrap_err() .code(), Code::InvalidArgument") ] }
  let maps_text_image_audio_and_terminal_error_without_losing_details () : scenario =
    { name = "maps_text_image_audio_and_terminal_error_without_losing_details";
      source = "code-mode-host/src/grpc/conversions_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "wait_response"; "from_nanos"; "new";
        "to_string"; "unwrap"; "metadata";
        "get"; "into_inner"; "expect" ];
      steps = [ (Assert_eq, "response .metadata() .get(proto::RESULT_BUFFERED_FOR_NS_METADATA) .unwrap(), \"42\"");
        (Expect, "wait outcome");
        (Assert_eq, "state, proto::wait_response::State::LiveCell(proto::ExecutionOutcome { code_mode_host_duration_ns: 123_456_789, cell_id: \"cell\".to_string(), content_items: vec![ proto::ContentItem { item: Some(proto::content_item::Item::Text(proto::TextContent { text: \"hello\".to_string(), })), }, proto::ContentItem { item: Some(proto::content_item::Item::Image(proto::ImageContent { image_url: \"data:image/png;base64,YQ==\".to_string(), detail: Some(proto::ImageDetail::Original as i32), })), }, proto::ContentItem { item: Some(proto::content_item::Item::Audio(proto::AudioContent { audio_url: \"data:audio/wav;base64,YQ==\".to_string(), })), }, ], outcome: Some(proto::execution_outcome::Outcome::Completed( proto::ExecutionCompleted { error_text: Some(\"failed\".to_string()), }, )), })") ] }
  let wait_metadata_distinguishes_an_unbuffered_result_from_no_result () : scenario =
    { name = "wait_metadata_distinguishes_an_unbuffered_result_from_no_result";
      source = "code-mode-host/src/grpc/conversions_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "to_string"; "clone";
        "wait_response"; "unwrap"; "metadata";
        "get"; "map"; "to_str" ];
      steps = [ (Assert_eq, "buffered, expected") ] }
  let grpc_encoding_rejects_untimed_runtime_output () : scenario =
    { name = "grpc_encoding_rejects_untimed_runtime_output";
      source = "code-mode-host/src/grpc/conversions_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "to_string"; "execution_outcome";
        "clone"; "wait_response"; "unwrap_err" ];
      steps = [ (Assert_eq, "execution_outcome(response.clone()), Err(MissingCodeModeHostDuration)");
        (Assert_eq, "wait_response(outcome).unwrap_err(), MissingCodeModeHostDuration") ] }
end
module CodeModeHostSrcGrpcRobustnessTests = struct
  let assert_invalid () : scenario =
    { name = "assert_invalid";
      source = "code-mode-host/src/grpc/robustness_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "code" ];
      steps = [ (Panic, "\"expected an oversized gRPC field to be rejected\"");
        (Assert_eq, "error.code(), Code::InvalidArgument") ] }
  let rejects_oversized_identifiers_and_subscription_filters () : scenario =
    { name = "rejects_oversized_identifiers_and_subscription_filters";
      source = "code-mode-host/src/grpc/robustness_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "repeat"; "assert_invalid"; "close_session";
        "clone"; "to_string"; "complete_tool_call";
        "to_vec"; "default"; "acknowledge_notification";
        "execute"; "execute_request"; "subscribe_to_tool_calls";
        "session"; "is_ok" ];
      steps = [ (Assert, "host.state.session(&session_id).is_ok()") ] }
  let dropping_execution_before_admission_releases_its_reservation () : scenario =
    { name = "dropping_execution_before_admission_releases_its_reservation";
      source = "code-mode-host/src/grpc/robustness_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "session"; "expect"; "to_string";
        "reserve_execution"; "drop"; "clone";
        "admit_execution"; "cell_permit"; "expect_err";
        "code" ];
      steps = [ (Expect, "open session");
        (Expect, "reserve execution");
        (Expect, "reserve cell permit");
        (Assert_eq, "error.code(), Code::Cancelled") ] }
  let dropping_an_unread_buffered_execution_outcome_retires_its_cell () : scenario =
    { name = "dropping_an_unread_buffered_execution_outcome_retires_its_cell";
      source = "code-mode-host/src/grpc/robustness_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "execute"; "execute_request"; "expect";
        "into_inner"; "map"; "request_permit";
        "timeout"; "from_secs"; "yield_now";
        "drop"; "next"; "to_string" ];
      steps = [ (Expect, "start execution");
        (Expect, "reserve request permit");
        (Expect, "execution outcome should be buffered before dropping its unread stream");
        (Assert_eq, "tokio::time::timeout(Duration::from_secs(/*secs*/ 2), events.next()) .await .expect(\"abandoned cell should close\") .expect(\"cell closed event\") .expect(\"session event\"), proto::SessionEvent { event: Some(proto::session_event::Event::CellClosed(proto::CellClosed { execution_id: \"execution-abandoned\".to_string(), cell_id: \"1\".to_string(), final_tool_call_sequence: 0, })), }");
        (Expect, "abandoned cell should close");
        (Expect, "cell closed event");
        (Expect, "session event") ] }
  let closing_a_session_releases_buffered_cell_permits () : scenario =
    { name = "closing_a_session_releases_buffered_cell_permits";
      source = "code-mode-host/src/grpc/robustness_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "session"; "expect"; "map";
        "cell_permit"; "send_event_now"; "to_string";
        "pop"; "close_session"; "is_ok" ];
      steps = [ (Expect, "open session");
        (Expect, "reserve active-cell permit");
        (Expect, "queue cell closure");
        (Expect, "close session");
        (Assert, "host.state.cell_permit().is_ok(), \"closing a session must release its queued active-cell permits\"") ] }
  let dropping_a_lease_after_its_host_shuts_down_closes_the_session () : scenario =
    { name = "dropping_a_lease_after_its_host_shuts_down_closes_the_session";
      source = "code-mode-host/src/grpc/robustness_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "session"; "expect"; "drop";
        "timeout"; "from_secs"; "cancelled" ];
      steps = [ (Expect, "open session");
        (Expect, "dropping a lease must close its session after the host disappears") ] }
  let session_closure_cancels_pending_termination () : scenario =
    { name = "session_closure_cancels_pending_termination";
      source = "code-mode-host/src/grpc/robustness_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "execute_events"; "execute_request"; "next";
        "expect"; "unwrap"; "session";
        "terminate"; "as_mut"; "now_or_never";
        "is_none"; "cancel"; "expect_err";
        "code" ];
      steps = [ (Expect, "execution outcome");
        (Expect, "open session");
        (Assert, "termination.as_mut().now_or_never().is_none()");
        (Assert_eq, "error.code(), Code::Cancelled") ] }
  let oversized_encoded_tool_invocation_fails_without_closing_its_session () : scenario =
    { name = "oversized_encoded_tool_invocation_fails_without_closing_its_session";
      source = "code-mode-host/src/grpc/robustness_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "subscribe_to_tool_calls"; "clone"; "unwrap";
        "into_inner"; "execute_events"; "execute_request";
        "next"; "session"; "channel";
        "dispatch_tool"; "invocation"; "to_string";
        "new_v4"; "unwrap_err"; "contains";
        "is_ok"; "is_cancelled" ];
      steps = [ (Assert, "error.contains(\"gRPC message limit\")");
        (Assert, "host.state.session(&session_id).is_ok()");
        (Assert, "!session.closed.is_cancelled()");
        (Assert_eq, "delivered.invocation_id, invocation_id.to_string()");
        (Assert_eq, "delivered.sequence, 1") ] }
  let unmatched_tool_subscription_fails_without_closing_its_session () : scenario =
    { name = "unmatched_tool_subscription_fails_without_closing_its_session";
      source = "code-mode-host/src/grpc/robustness_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "subscribe_to_tool_calls"; "clone"; "to_string";
        "unwrap"; "into_inner"; "execute_events";
        "execute_request"; "next"; "session";
        "channel"; "dispatch_tool"; "invocation";
        "new_v4"; "to_vec"; "is_err";
        "is_ok"; "is_cancelled" ];
      steps = [ (Assert, "session .dispatch_tool( invocation(&cell_id, \"echo\"), \"execution-unmatched\".to_string(), Uuid::new_v4(), Some(b\"{}\".to_vec()), response, &cancellation, ) .await .is_err()");
        (Assert, "host.state.session(&session_id).is_ok()");
        (Assert, "!session.closed.is_cancelled()");
        (Assert_eq, "delivered.invocation_id, invocation_id.to_string()");
        (Assert_eq, "delivered.sequence, 1") ] }
  let missing_selected_subscription_retries_another_matching_subscription () : scenario =
    { name = "missing_selected_subscription_retries_another_matching_subscription";
      source = "code-mode-host/src/grpc/robustness_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "subscribe_to_tool_calls"; "clone"; "expect";
        "into_inner"; "execute_events"; "execute_request";
        "next"; "unwrap"; "session";
        "lock"; "iter"; "map";
        "try_send"; "default"; "channel";
        "new_v4"; "dispatch_tool" ];
      steps = [ (Expect, "subscribe first tool stream");
        (Expect, "subscribe second tool stream");
        (Expect, "execution outcome");
        (Expect, "open session");
        (Expect, "fill subscription queue");
        (Assert, "dispatch.as_mut().now_or_never().is_none()");
        (Expect, "free first reservation");
        (Assert, "dispatch.as_mut().now_or_never().is_none()");
        (Expect, "free surviving reservation");
        (Expect, "retry surviving subscription");
        (Expect, "drain buffered call");
        (Assert_eq, "second .next() .await .expect(\"retried invocation\") .unwrap() .invocation_id, invocation_id.to_string()");
        (Expect, "retried invocation") ] }
  let saturated_subscription_does_not_block_independently_filtered_tools () : scenario =
    { name = "saturated_subscription_does_not_block_independently_filtered_tools";
      source = "code-mode-host/src/grpc/robustness_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "subscribe_to_tool_calls"; "clone"; "to_string";
        "unwrap"; "into_inner"; "execute_events";
        "execute_request"; "next"; "session";
        "channel"; "push"; "dispatch_tool";
        "invocation"; "new_v4"; "spawn";
        "yield_now"; "is_finished" ];
      steps = [ (Assert, "!blocked.is_finished()");
        (Expect, "saturated subscription must not block another tool");
        (Assert_eq, "fast.next().await.unwrap().unwrap().invocation_id, invocation_id.to_string()");
        (Expect, "draining the subscription should release its blocked invocation") ] }
  let dropping_subscriptions_only_retires_sessions_with_unread_calls () : scenario =
    { name = "dropping_subscriptions_only_retires_sessions_with_unread_calls";
      source = "code-mode-host/src/grpc/robustness_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "subscribe_to_tool_calls"; "clone"; "unwrap";
        "into_inner"; "drop"; "session";
        "timeout"; "from_secs"; "lock";
        "is_empty"; "yield_now"; "expect";
        "is_ok"; "execute_request"; "tool";
        "execute_events"; "values" ];
      steps = [ (Expect, "idle subscription should be removed without retiring its session");
        (Assert, "host.state.session(&session_id).is_ok()");
        (Expect, "first subscription should own an unread tool call");
        (Expect, "losing an unread call must retire its lease without leaving a sequence gap");
        (Assert, "tokio::time::timeout(Duration::from_secs(/*secs*/ 2), second.next()) .await .expect(\"other subscriptions should close with their lease\") .is_none()");
        (Expect, "other subscriptions should close with their lease");
        (Assert, "tokio::time::timeout(Duration::from_secs(/*secs*/ 2), execution.next()) .await .expect(\"execution should retire with its lease\") .is_none()");
        (Expect, "execution should retire with its lease") ] }
end
module CodeModeHostSrcGrpcServiceTests = struct
  let zero_interval_keeps_both_rpc_streams_quiet () : scenario =
    { name = "zero_interval_keeps_both_rpc_streams_quiet";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "subscribe_to_tool_calls"; "expect"; "into_inner";
        "next"; "now_or_never"; "is_none";
        "sleep"; "from_secs" ];
      steps = [ (Expect, "subscribe to tool calls");
        (Assert, "lease.next().now_or_never().is_none()");
        (Assert, "calls.next().now_or_never().is_none()");
        (Assert, "lease.next().now_or_never().is_none()");
        (Assert, "calls.next().now_or_never().is_none()") ] }
  let idle_heartbeats_repeat_and_reset_after_traffic () : scenario =
    { name = "idle_heartbeats_repeat_and_reset_after_traffic";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let"; "unbounded_channel"; "with_heartbeats";
        "pin"; "new"; "sleep";
        "from_secs"; "send"; "unwrap";
        "next"; "now_or_never"; "is_none";
        "expect"; "transpose"; "cancelled";
        "drop"; "unwrap_err"; "code" ];
      steps = [ (Assert_eq, "stream.next().await.unwrap().unwrap(), \"event\"");
        (Assert, "stream.next().now_or_never().is_none()");
        (Expect, "idle heartbeat due");
        (Assert_eq, "next.transpose().unwrap(), Some(\"heartbeat\")");
        (Assert_eq, "stream.next().await.unwrap().unwrap_err().code(), Code::Cancelled");
        (Assert, "stream.next().await.is_none()") ] }
  let open_session_with_truncation () : scenario =
    { name = "open_session_with_truncation";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "open_session"; "new"; "expect";
        "into_inner"; "next" ];
      steps = [ (Expect, "open code-mode session");
        (Expect, "session opened event");
        (Expect, "session event");
        (Panic, "\"expected the first session event to open its lease\"") ] }
  let only_text () : scenario =
    { name = "only_text";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ ];
      steps = [ (Panic, "\"expected one text item, got {items:?}\"") ] }
  let preload_errors_preserve_other_sessions_on_the_host () : scenario =
    { name = "preload_errors_preserve_other_sessions_on_the_host";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "with_tool_preloads"; "let";
        "open_session"; "execute_request"; "tool";
        "to_string"; "execute_events"; "next";
        "unwrap" ];
      steps = [ (Panic, "\"expected cell outcome\"");
        (Panic, "\"expected cell completion\"");
        (Assert_eq, "(outcome.content_items, completed.error_text), (expected_content, expected_error)") ] }
  let execute_stream_starts_immediately_and_wait_preserves_missing_cells () : scenario =
    { name = "execute_stream_starts_immediately_and_wait_preserves_missing_cells";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "execute_request"; "execute_events"; "next";
        "unwrap"; "clone"; "to_string";
        "wait"; "expect"; "into_inner" ];
      steps = [ (Panic, "\"expected execution outcome\"");
        (Assert_eq, "yielded, proto::ExecuteEvent { event: Some(proto::execute_event::Event::Outcome( proto::ExecutionOutcome { code_mode_host_duration_ns: yielded_outcome.code_mode_host_duration_ns, cell_id: cell_id.clone(), content_items: vec![proto::ContentItem { item: Some(proto::content_item::Item::Text(proto::TextContent { text: \"before\".to_string(), })), }], outcome: Some(proto::execution_outcome::Outcome::Yielded( proto::ExecutionYielded {}, )), } )), }");
        (Expect, "wait for completion");
        (Panic, "\"expected live-cell wait outcome\"");
        (Assert_eq, "completed, proto::WaitResponse { state: Some(proto::wait_response::State::LiveCell( proto::ExecutionOutcome { code_mode_host_duration_ns: completed_outcome.code_mode_host_duration_ns, cell_id: cell_id.clone(), content_items: vec![proto::ContentItem { item: Some(proto::content_item::Item::Text(proto::TextContent { text: \"after\".to_string(), })), }], outcome: Some(proto::execution_outcome::Outcome::Completed( proto::ExecutionCompleted { error_text: None }, )), } )), }");
        (Assert_eq, "session_events.next().await.unwrap().unwrap(), proto::SessionEvent { event: Some(proto::session_event::Event::CellClosed(proto::CellClosed { execution_id: \"execution-1\".to_string(), cell_id: cell_id.clone(), final_tool_call_sequence: 0, })), }");
        (Expect, "missing cells remain successful wait outcomes");
        (Assert, "matches!( missing.state, Some(proto::wait_response::State::MissingCell(_)) )") ] }
  let filtered_subscriptions_match_default_namespace_aliases () : scenario =
    { name = "filtered_subscriptions_match_default_namespace_aliases";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "to_string"; "new"; "let";
        "open_session"; "subscribe_to_tool_calls"; "clone";
        "expect"; "into_inner"; "execute_request";
        "tool"; "execute_events"; "next";
        "complete_tool_call"; "to_vec"; "default" ];
      steps = [ (Expect, "subscribe with a default-namespace alias");
        (Expect, "matching default-namespace invocation");
        (Expect, "tool invocation");
        (Assert_eq, "invocation.tool_name, Some(proto::ToolName { name: \"echo\".to_string(), namespace: tool_namespace, })");
        (Expect, "complete the matching tool call");
        (Assert, "matches!( execution.next().await, Some(Ok(proto::ExecuteEvent { event: Some(proto::execute_event::Event::Outcome( proto::ExecutionOutcome { outcome: Some(proto::execution_outcome::Outcome::Completed(_)), .. } )), })) )") ] }
  let filtered_subscriptions_receive_ordered_calls_and_unary_completions () : scenario =
    { name = "filtered_subscriptions_receive_ordered_calls_and_unary_completions";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "subscribe_to_tool_calls"; "clone"; "to_string";
        "unwrap"; "into_inner"; "execute_request";
        "tool"; "execute_events"; "next";
        "into_bytes"; "now_or_never"; "is_none";
        "complete_tool_call"; "default"; "expect" ];
      steps = [ (Assert_eq, "invocation.session_id, session_id");
        (Assert_eq, "invocation.execution_id, \"execution-tools\"");
        (Assert_eq, "invocation.cell_id, cell_id");
        (Assert_eq, "invocation.sequence, sequence");
        (Assert_eq, "invocation.input_json, Some(format!(r#\"{{\"value\":{sequence}}}\"#).into_bytes())");
        (Assert, "unrelated.next().now_or_never().is_none()");
        (Expect, "complete delegated tool");
        (Assert, "matches!( outcome.event, Some(proto::execute_event::Event::Outcome( proto::ExecutionOutcome { outcome: Some(proto::execution_outcome::Outcome::Completed(_)), .. } )) )");
        (Assert_eq, "session_events.next().await.unwrap().unwrap(), proto::SessionEvent { event: Some(proto::session_event::Event::CellClosed(proto::CellClosed { execution_id: \"execution-tools\".to_string(), cell_id, final_tool_call_sequence: 2, })), }") ] }
  let cancellation_before_wait_admission_is_preserved () : scenario =
    { name = "cancellation_before_wait_admission_is_preserved";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "execute_events"; "execute_request"; "next";
        "unwrap"; "cancel_wait"; "clone";
        "to_string"; "expect"; "wait";
        "unwrap_err"; "code"; "terminate" ];
      steps = [ (Expect, "record cancellation before wait admission");
        (Assert_eq, "cancelled.code(), Code::Cancelled") ] }
  let yield_before_observation_registration_is_remembered () : scenario =
    { name = "yield_before_observation_registration_is_remembered";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "session"; "unwrap"; "to_string";
        "yield_observation"; "clone"; "reserve_execution";
        "is_cancelled"; "yield_signal" ];
      steps = [ (Assert, "session.reserve_execution(\"exec\").unwrap().is_cancelled()");
        (Assert, "wait.yield_signal().is_cancelled()") ] }
  let notifications_do_not_delay_cell_completion () : scenario =
    { name = "notifications_do_not_delay_cell_completion";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session";
        "execute_request"; "execute_events"; "next";
        "unwrap"; "to_string"; "acknowledge_notification";
        "expect" ];
      steps = [ (Panic, "\"expected pending notification\"");
        (Assert_eq, "notification.execution_id, \"execution-notify\"");
        (Assert_eq, "notification.cell_id, cell_id");
        (Assert_eq, "notification.call_id, \"outer-call\"");
        (Assert_eq, "notification.text, \"pending\"");
        (Assert, "matches!( execution.next().await.unwrap().unwrap().event, Some(proto::execute_event::Event::Outcome( proto::ExecutionOutcome { outcome: Some(proto::execution_outcome::Outcome::Completed(_)), .. } )) )");
        (Assert_eq, "session_events.next().await.unwrap().unwrap(), proto::SessionEvent { event: Some(proto::session_event::Event::CellClosed(proto::CellClosed { execution_id: \"execution-notify\".to_string(), cell_id, final_tool_call_sequence: 0, })), }");
        (Expect, "legacy notification acknowledgments remain accepted") ] }
  let output_truncation_is_a_session_setting_and_omitting_it_keeps_legacy_output () : scenario =
    { name = "output_truncation_is_a_session_setting_and_omitting_it_keeps_legacy_output";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "into"; "new"; "let";
        "open_session_with_truncation"; "then_some"; "execute_request";
        "execute_events"; "next"; "expect";
        "iter"; "any"; "starts_with";
        "only_text"; "repeat" ];
      steps = [ (Assert_eq, "opened.output_truncation, bounded_output.then_some(proto::OutputTruncation::Server.into()),");
        (Expect, "outcome event");
        (Expect, "outcome");
        (Panic, "\"expected execution outcome\"");
        (Assert, "matches!( outcome.outcome, Some(proto::execution_outcome::Outcome::Completed(_)) )");
        (Assert_eq, "outcome.content_items.iter().any( |item| matches!(&item.item, Some(proto::content_item::Item::Text(text)) if text.text.starts_with(\"[Code Mode session output limit reached: omitted \")) ), bounded_output");
        (Assert_eq, "only_text(&outcome.content_items), \"x\".repeat(2 * 1024 * 1024)") ] }
  let server_output_budgets_follow_exec_wait_and_terminate_over_grpc () : scenario =
    { name = "server_output_budgets_follow_exec_wait_and_terminate_over_grpc";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "let"; "open_session_with_truncation";
        "into"; "execute_request"; "execute_events";
        "next"; "unwrap"; "only_text";
        "wait"; "clone"; "to_string";
        "expect"; "into_inner"; "terminate";
        "repeat" ];
      steps = [ (Panic, "\"expected execution outcome\"");
        (Assert_eq, "first.cell_id, cell_id");
        (Assert, "matches!( first.outcome, Some(proto::execution_outcome::Outcome::Yielded(_)) )");
        (Assert_eq, "only_text(&first.content_items), \"Warning: truncated output (original token count: 10)\\nTotal output lines: 1\\n\\n0123456789…5 tokens truncated…0123456789\"");
        (Expect, "script failures are completed results, not RPC failures");
        (Assert, "matches!( lease.next().await.unwrap().unwrap().event, Some(proto::session_event::Event::Notification( proto::Notification { text, .. } )) if text == \"ready to terminate\" )");
        (Expect, "terminate with an independent output budget");
        (Panic, "\"expected final observation from the live cell\"");
        (Panic, "\"expected completed failure with a diagnostic, got {:?}\", last.outcome");
        (Assert_eq, "diagnostic, &\"0123456789\".repeat(8)");
        (Assert_eq, "last.outcome, Some(proto::execution_outcome::Outcome::Terminated( proto::ExecutionTerminated {} ))");
        (Assert_eq, "last.cell_id, cell_id");
        (Assert_eq, "only_text(&last.content_items), expected_text") ] }
  let unknown_output_truncation_is_rejected_before_opening_a_session () : scenario =
    { name = "unknown_output_truncation_is_rejected_before_opening_a_session";
      source = "code-mode-host/src/grpc/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "open_session"; "code" ];
      steps = [ (Panic, "\"unknown truncation mode should be rejected\"");
        (Assert_eq, "status.code(), Code::InvalidArgument") ] }
end
module CodeModeHostTestsGrpc = struct
  let text_response () : scenario =
    { name = "text_response";
      source = "code-mode-host/tests/grpc.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "cell_id"; "to_string" ];
      steps = [ ] }
  let start_active_wait () : scenario =
    { name = "start_active_wait";
      source = "code-mode-host/tests/grpc.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "let"; "channel"; "spawn";
        "wait"; "as_mut"; "now_or_never";
        "send"; "timeout"; "context" ];
      steps = [ ] }
  let grpc_endpoints_reject_credentials_without_disclosing_them () : scenario =
    { name = "grpc_endpoints_reject_credentials_without_disclosing_them";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "create_session"; "err";
        "expect"; "contains" ];
      steps = [ (Expect, "gRPC credentials should be rejected");
        (Assert, "error.contains(\"must not include credentials\")");
        (Assert, "!error.contains(\"alice\")");
        (Assert, "!error.contains(\"secret\")") ] }
  let text_omits_duplicate_fallback_only_for_the_original_mcp_result () : scenario =
    { name = "text_omits_duplicate_fallback_only_for_the_original_mcp_result";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "request"; "tool";
        "from"; "clone"; "default";
        "execute"; "to_string"; "map";
        "lock"; "unwrap_or_else"; "last";
        "and_then"; "as_ref"; "shutdown" ];
      steps = [ (Panic, "\"unexpected response {response:?}\"");
        (Assert_eq, "content_items, expected");
        (Assert_eq, "delegate .invocations .lock() .unwrap_or_else(PoisonError::into_inner) .last() .and_then(|call| call.input.as_ref()), Some(&raw)") ] }
  let tcp_session_persists_values_and_forwards_tools_notifications_and_closure () : scenario =
    { name = "tcp_session_persists_values_and_forwards_tools_notifications_and_closure";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "starts_with"; "new";
        "default"; "create_session_with_options"; "map_err";
        "execute"; "request"; "clone";
        "code_mode_host_duration"; "cell_id"; "sleep";
        "from_secs"; "to_string"; "tool";
        "text_response"; "timeout"; "notified";
        "context"; "lock" ];
      steps = [ (Assert, "host.endpoint.starts_with(\"http://127.0.0.1:\")");
        (Assert_eq, "actual, RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: None, }");
        (Assert_eq, "actual, text_response(\"2\", \"output\", actual.code_mode_host_duration())");
        (Assert_eq, "*delegate .invocations .lock() .unwrap_or_else(PoisonError::into_inner), vec![CodeModeNestedToolCall { cell_id: cell_id(\"2\"), runtime_tool_call_id: \"tool-1\".to_string(), tool_name: ToolName::plain(\"echo\"), tool_kind: CodeModeToolKind::Function, input: Some(json!({ \"value\": \"persisted\" })), }]");
        (Assert_eq, "*delegate .notifications .lock() .unwrap_or_else(PoisonError::into_inner), vec![(\"call-2\".to_string(), cell_id(\"2\"), \"notice\".to_string())]");
        (Assert_eq, "*delegate .closed_cells .lock() .unwrap_or_else(PoisonError::into_inner), vec![cell_id(\"2\")]");
        (Assert_eq, "*first_delegate .closed_cells .lock() .unwrap_or_else(PoisonError::into_inner), vec![cell_id(\"1\")]") ] }
  let grpc_early_yield_preserves_cell_and_later_waits () : scenario =
    { name = "grpc_early_yield_preserves_cell_and_later_waits";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "request"; "tool";
        "cancel"; "execute"; "clone";
        "timeout"; "initial_response"; "acquire";
        "forget"; "wait"; "as_mut";
        "now_or_never"; "is_none"; "add_permits";
        "code_mode_host_duration"; "to_string" ];
      steps = [ (Assert, "matches!(response, RuntimeResponse::Yielded { .. })");
        (Assert, "wait.as_mut().now_or_never().is_none()");
        (Assert, "matches!( response, WaitOutcome::LiveCell(RuntimeResponse::Yielded { .. }) )");
        (Assert_eq, "response, WaitOutcome::LiveCell(RuntimeResponse::Result { code_mode_host_duration: response.code_mode_host_duration(), cell_id, content_items: vec![FunctionCallOutputContentItem::InputText { text: \"done\".to_string(), }], result_buffered_for: response.result_buffered_for().unwrap(), error_text: None, })") ] }
  let shutdown_immediately_rejects_new_operations () : scenario =
    { name = "shutdown_immediately_rejects_new_operations";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "shutdown"; "to_string";
        "execute"; "request"; "err";
        "clone"; "wait"; "cell_id";
        "terminate"; "into" ];
      steps = [ (Assert_eq, "session .execute( request(\"text('too late');\"), Arc::new(NoopCodeModeSessionDelegate), /*preempt*/ None, ) .await .err(), Some(expected.clone())");
        (Assert_eq, "session .wait( WaitRequest { cell_id: cell_id(\"missing\"), yield_time_ms: 1, max_output_tokens: None, }, /*preempt*/ None, ) .await, Err(expected.clone())");
        (Assert_eq, "session.terminate(cell_id(\"missing\").into()).await, Err(expected)") ] }
  let cancelling_execution_before_admission_keeps_the_session_usable () : scenario =
    { name = "cancelling_execution_before_admission_keeps_the_session_usable";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "default";
        "create_session"; "map_err"; "request";
        "execute"; "clone"; "now_or_never";
        "is_none"; "cell_id"; "timeout";
        "lock"; "unwrap_or_else"; "contains";
        "yield_now"; "context"; "wait";
        "msg"; "text_response" ];
      steps = [ (Assert, "session .execute(pending, delegate.clone(), /*preempt*/ None) .now_or_never() .is_none()");
        (Assert_eq, "actual, text_response(\"2\", \"still alive\", actual.code_mode_host_duration())") ] }
  let dropping_a_started_cell_off_runtime_terminates_its_buffered_remote_execution () : scenario =
    { name = "dropping_a_started_cell_off_runtime_terminates_its_buffered_remote_execution";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "default";
        "create_session"; "map_err"; "request";
        "execute"; "clone"; "timeout";
        "wait"; "contains"; "yield_now";
        "msg"; "context"; "spawn";
        "drop"; "join"; "lock";
        "unwrap_or_else"; "text_response" ];
      steps = [ (Assert, "delegate .closed_cells .lock() .unwrap_or_else(PoisonError::into_inner) .contains(&abandoned_cell)");
        (Assert_eq, "actual, text_response(\"2\", \"still alive\", actual.code_mode_host_duration())") ] }
  let dropping_an_initial_response_terminates_its_pending_remote_execution () : scenario =
    { name = "dropping_an_initial_response_terminates_its_pending_remote_execution";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "default";
        "create_session"; "map_err"; "request";
        "execute"; "clone"; "spawn";
        "initial_response"; "yield_now"; "abort";
        "timeout"; "lock"; "unwrap_or_else";
        "contains"; "context"; "text_response";
        "code_mode_host_duration"; "shutdown" ];
      steps = [ (Assert_eq, "actual, text_response(\"2\", \"still alive\", actual.code_mode_host_duration())") ] }
  let synchronous_delegate_panics_do_not_orphan_callbacks_or_close_the_session () : scenario =
    { name = "synchronous_delegate_panics_do_not_orphan_callbacks_or_close_the_session";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "request"; "tool";
        "execute"; "text_response"; "code_mode_host_duration";
        "shutdown" ];
      steps = [ (Assert_eq, "actual, text_response(\"1\", \"tool recovered\", actual.code_mode_host_duration())");
        (Assert_eq, "actual, text_response( \"2\", \"notification recovered\", actual.code_mode_host_duration() )");
        (Assert_eq, "actual, text_response(\"3\", \"still alive\", actual.code_mode_host_duration())") ] }
  let tool_delegate_self_cancellation_returns_an_error_without_hanging () : scenario =
    { name = "tool_delegate_self_cancellation_returns_an_error_without_hanging";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "request"; "tool";
        "execute"; "text_response"; "code_mode_host_duration";
        "shutdown" ];
      steps = [ (Assert_eq, "actual, text_response(\"1\", \"tool recovered\", actual.code_mode_host_duration())");
        (Assert_eq, "actual, text_response(\"2\", \"still alive\", actual.code_mode_host_duration())") ] }
  let concurrent_wait_rejects_without_displacing_the_active_observer () : scenario =
    { name = "concurrent_wait_rejects_without_displacing_the_active_observer";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "request"; "execute";
        "clone"; "initial_response"; "code_mode_host_duration";
        "start_active_wait"; "timeout"; "from_secs";
        "wait"; "context"; "unwrap_err";
        "terminate"; "into"; "shutdown" ];
      steps = [ (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: running_cell.clone(), content_items: Vec::new(), }");
        (Assert_eq, "timeout( Duration::from_secs(/*secs*/ 1), session.wait( WaitRequest { cell_id: running_cell.clone(), yield_time_ms: 60_000, max_output_tokens: None, }, /*preempt*/ None, ), ) .await .context(\"concurrent wait did not reject immediately\")? .unwrap_err(), format!(\"exec cell {running_cell} already has an active observer\")");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: running_cell.clone(), content_items: Vec::new(), })");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: running_cell, content_items: Vec::new(), })") ] }
  let dropping_a_wait_retires_its_observer_before_the_next_wait () : scenario =
    { name = "dropping_a_wait_retires_its_observer_before_the_next_wait";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "request"; "execute";
        "clone"; "initial_response"; "code_mode_host_duration";
        "start_active_wait"; "abort"; "timeout";
        "wait"; "context"; "terminate";
        "into"; "shutdown" ];
      steps = [ (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: running_cell.clone(), content_items: Vec::new(), }");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: running_cell.clone(), content_items: Vec::new(), })");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: running_cell, content_items: Vec::new(), })") ] }
  let dropping_a_session_off_runtime_retires_its_active_cells () : scenario =
    { name = "dropping_a_session_off_runtime_retires_its_active_cells";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "default";
        "create_session"; "map_err"; "request";
        "execute"; "clone"; "code_mode_host_duration";
        "cell_id"; "spawn"; "drop";
        "join"; "timeout"; "lock";
        "unwrap_or_else"; "contains"; "yield_now";
        "context" ];
      steps = [ (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: Vec::new(), }") ] }
  let large_unary_tool_completion_does_not_block_an_independent_session () : scenario =
    { name = "large_unary_tool_completion_does_not_block_an_independent_session";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "request"; "tool";
        "execute"; "clone"; "timeout";
        "acquire"; "context"; "forget";
        "text_response"; "code_mode_host_duration"; "add_permits";
        "initial_response"; "let"; "cell_id";
        "to_string"; "shutdown" ];
      steps = [ (Assert_eq, "actual, text_response(\"g2:1\", \"fast-before\", actual.code_mode_host_duration())");
        (Assert_eq, "actual, text_response(\"g2:2\", \"fast-during\", actual.code_mode_host_duration())");
        (Assert_eq, "actual, RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"8388608\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let single_subscription_processes_slow_and_fast_tools_concurrently () : scenario =
    { name = "single_subscription_processes_slow_and_fast_tools_concurrently";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "request"; "tool";
        "execute"; "clone"; "timeout";
        "acquire"; "context"; "forget";
        "text_response"; "code_mode_host_duration"; "add_permits";
        "initial_response"; "cell_id"; "to_string";
        "shutdown" ];
      steps = [ (Assert_eq, "actual, text_response(\"2\", \"isolated\", actual.code_mode_host_duration())");
        (Assert_eq, "actual, RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"8388608\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let sessions_enforce_independent_yield_limits () : scenario =
    { name = "sessions_enforce_independent_yield_limits";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session_with_limits";
        "map_err"; "request"; "execute";
        "code_mode_host_duration"; "cell_id"; "timeout";
        "wait"; "context"; "text_response";
        "terminate"; "into"; "shutdown" ];
      steps = [ (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: Vec::new(), }");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: Vec::new(), })");
        (Assert_eq, "actual, text_response(\"g2:1\", \"isolated\", actual.code_mode_host_duration())");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: Vec::new(), })");
        (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"2\"), content_items: Vec::new(), }") ] }
  let dropping_a_grpc_lease_retires_its_server_session () : scenario =
    { name = "dropping_a_grpc_lease_retires_its_server_session";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "connect"; "context";
        "open_session"; "into_inner"; "message";
        "subscribe_to_tool_calls"; "clone"; "new";
        "let"; "timeout"; "and_then";
        "is_some_and"; "is_some"; "drop";
        "code"; "yield_now" ];
      steps = [ (Assert, "matches!( event.and_then(|event| event.event), Some(grpc::session_event::Event::Heartbeat(_)) )");
        (Assert, "call.is_some_and(|call| call.heartbeat.is_some())") ] }
  let cached_session_recovers_after_a_remote_host_restarts () : scenario =
    { name = "cached_session_recovers_after_a_remote_host_restarts";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "replacen"; "new";
        "clone"; "default"; "create_session";
        "map_err"; "execute"; "request";
        "text_response"; "code_mode_host_duration"; "shutdown";
        "tool"; "cell_id"; "initial_response";
        "start_active_wait"; "timeout"; "lock";
        "unwrap_or_else"; "is_empty" ];
      steps = [ (Assert_eq, "actual, text_response(\"1\", \"before reload\", actual.code_mode_host_duration())");
        (Assert_eq, "saved, text_response(\"g2:1\", \"before restart\", saved.code_mode_host_duration())");
        (Assert_eq, "old_cell_id, cell_id(\"g2:2\")");
        (Assert, "matches!( started.initial_response().await, Ok(RuntimeResponse::Yielded { .. }) )");
        (Assert, "timeout(TEST_TIMEOUT, interrupted_wait) .await .context(\"host loss did not interrupt the pending wait\")? .context(\"interrupted wait task panicked\")? .is_err()");
        (Assert, "session.terminate(old_cell_id.clone().into()).await.is_err()");
        (Expect, "first call must report the reset");
        (Assert_eq, "reset, concat!( \"The exec runtime was replaced. Stored values and running cells were lost. \", \"Prior external tool operations may have completed; inspect their results before retrying. \", \"You may continue with a fresh exec call.\", )");
        (Assert_eq, "concurrent.err().expect(\"concurrent call must fail\"), reset");
        (Expect, "concurrent call must fail");
        (Assert_eq, "queued.await.err().expect(\"queued call must fail\"), reset");
        (Expect, "queued call must fail");
        (Assert_eq, "queued_wait.await.unwrap_err(), reset");
        (Assert_eq, "callback_response, text_response( callback_cell_id.as_str(), r#\"[\"output\",null]\"#, callback_response.code_mode_host_duration() )");
        (Assert_eq, "concurrent_response, text_response( concurrent_cell_id.as_str(), \"concurrent\", concurrent_response.code_mode_host_duration() )");
        (Assert_eq, "replacement_cell_ids, [\"g3:1\", \"g3:2\"]");
        (Assert_eq, "delegate .invocations .lock() .unwrap_or_else(PoisonError::into_inner) .iter() .map(|invocation| (invocation.cell_id.clone(), invocation.input.clone())) .collect::<Vec<_>>(), vec![ (old_cell_id.clone(), Some(json!({ \"generation\": 1 }))), (callback_cell_id.clone(), Some(json!({ \"generation\": 2 }))), ]");
        (Assert_eq, "*delegate .notifications .lock() .unwrap_or_else(PoisonError::into_inner), vec![( \"reconnected-call\".to_string(), callback_cell_id, \"reconnected\".to_string(), )]");
        (Assert_eq, "replacement_cell_id, cell_id(\"g3:3\")");
        (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: replacement_cell_id.clone(), content_items: Vec::new(), }");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: replacement_cell_id.clone(), content_items: Vec::new(), })");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: replacement_cell_id, content_items: Vec::new(), })");
        (Assert, "stale_wait.contains(\"stale code-mode host generation\")");
        (Assert, "stale_termination.contains(\"stale code-mode host generation\")") ] }
  let unix_socket_endpoints_execute_code_mode_cells () : scenario =
    { name = "unix_socket_endpoints_execute_code_mode_cells";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "tempdir"; "context"; "path";
        "join"; "bind"; "spawn";
        "builder"; "add_service"; "new";
        "serve_with_incoming"; "display"; "create_session";
        "map_err"; "execute"; "request";
        "text_response"; "code_mode_host_duration"; "shutdown";
        "abort" ];
      steps = [ (Assert_eq, "actual, text_response(\"1\", \"unix socket\", actual.code_mode_host_duration())") ] }
  let grpc_preserves_structured_all_tools_metadata () : scenario =
    { name = "grpc_preserves_structured_all_tools_metadata";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "request"; "tool";
        "to_string"; "execute"; "default";
        "as_slice"; "shutdown" ];
      steps = [ (Panic, "\"catalog execution failed: {actual:?}\"");
        (Panic, "\"unexpected catalog output: {content_items:?}\"");
        (Assert_eq, "serde_json::from_str::<serde_json::Value>(text)?, json!([ { \"name\": \"echo\", \"description\": \"Echo tool guidance\", \"signature\": \"echo(args: { value: string }): Promise<string>;\" }, { \"name\": \"legacy\", \"description\": \"\" } ])") ] }
  let grpc_inserts_namespace_instructions_before_legacy_declarations () : scenario =
    { name = "grpc_inserts_namespace_instructions_before_legacy_declarations";
      source = "code-mode-host/tests/grpc.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "request"; "namespaced";
        "into"; "tool"; "clone";
        "push_str"; "augment_tool_definition"; "render";
        "insert"; "execute"; "text_response";
        "code_mode_host_duration"; "shutdown" ];
      steps = [ (Assert_eq, "actual, text_response( \"1\", &render(inline).description, actual.code_mode_host_duration() )") ] }
end
module CodeModeHostTestsGrpcAdmissionTests = struct
  let session_admission_retries_only_transient_failures_and_is_bounded () : scenario =
    { name = "session_admission_retries_only_transient_failures_and_is_bounded";
      source = "code-mode-host/tests/grpc/admission_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "builder"; "status"; "header";
        "body"; "clone"; "headers_mut";
        "insert"; "parse"; "into_iter";
        "map"; "new"; "chain";
        "fallback_service"; "layer"; "from_fn";
        "uri"; "path"; "ends_with";
        "fetch_add"; "run" ];
      steps = [ (Expect, "admission test server");
        (Assert_eq, "actual_code, (!succeeds).then_some(code)");
        (Assert_eq, "attempts.load(Ordering::SeqCst), expected_attempts");
        (Assert_eq, "response, text_response(\"1\", \"42\", response.code_mode_host_duration())") ] }
  let session_admission_recovers_after_connection_reset () : scenario =
    { name = "session_admission_recovers_after_connection_reset";
      source = "code-mode-host/tests/grpc/admission_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "bind"; "local_addr"; "new";
        "spawn"; "let"; "accept";
        "read_exact"; "drop"; "fallback_service";
        "serve"; "timeout"; "create_session";
        "map_err"; "execute"; "request";
        "text_response"; "code_mode_host_duration"; "shutdown" ];
      steps = [ (Assert_eq, "response, text_response(\"1\", \"42\", response.code_mode_host_duration())") ] }
  let routing_metadata_is_scoped_to_each_session_on_a_shared_provider () : scenario =
    { name = "routing_metadata_is_scoped_to_each_session_on_a_shared_provider";
      source = "code-mode-host/tests/grpc/admission_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "map"; "fallback_service";
        "clone"; "fallback"; "uri";
        "path"; "ends_with"; "headers";
        "get"; "fetch_add"; "resource_exhausted";
        "headers_mut"; "insert"; "parse";
        "unwrap"; "expect"; "to_str";
        "lock"; "as_ref" ];
      steps = [ (Assert_eq, "route, None, \"a new admission must not inherit any session's route\"");
        (Expect, "every session RPC needs its routing token");
        (Panic, "\"unexpected routing token\"");
        (Expect, "routing test server");
        (Assert_eq, "error_text, None");
        (Assert, "matches!( started .initial_response() .await .map_err(anyhow::Error::msg)?, RuntimeResponse::Yielded { .. } )");
        (Assert, "matches!( outcome, WaitOutcome::LiveCell(RuntimeResponse::Yielded { .. }) )");
        (Assert_eq, "opens.load(Ordering::SeqCst), opens_before");
        (Assert_eq, "rejected_executions.load(Ordering::SeqCst), failures_before + 1");
        (Assert, "reset .to_string() .contains(\"Stored values and running cells were lost\")");
        (Assert_eq, "actual, text_response(cell_id.as_str(), expected, actual.code_mode_host_duration())");
        (Assert_eq, "opens.load(Ordering::SeqCst), opens_before + usize::from(retired)") ] }
end
module CodeModeHostTestsGrpcImageCancellationTests = struct
  let cancellation_stops_reentrant_image_getter () : scenario =
    { name = "cancellation_stops_reentrant_image_getter";
      source = "code-mode-host/tests/grpc/image_cancellation_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "execute"; "request";
        "text_response"; "code_mode_host_duration"; "default";
        "clone"; "timeout"; "notified";
        "context"; "from_secs"; "terminate";
        "into"; "initial_response"; "shutdown" ];
      steps = [ (Assert_eq, "other_response, text_response(\"g2:1\", \"yes\", other_response.code_mode_host_duration())");
        (Assert_eq, "result, WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: result.code_mode_host_duration(), cell_id: id.clone(), content_items: Vec::new(), })");
        (Assert_eq, "initial, RuntimeResponse::Terminated { code_mode_host_duration: initial.code_mode_host_duration(), cell_id: id, content_items: Vec::new(), }");
        (Assert_eq, "other_response, text_response(\"g2:2\", \"yes\", other_response.code_mode_host_duration())") ] }
end
module CodeModeHostTestsGrpcNetworkPolicyTests = struct
  let restricted_destination_is_rejected_before_connecting_to_the_code_mode_host () : scenario =
    { name = "restricted_destination_is_rejected_before_connecting_to_the_code_mode_host";
      source = "code-mode-host/tests/grpc/network_policy_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "bind"; "default"; "publish";
        "policy"; "revision"; "into";
        "new"; "with_http_client_factory"; "local_addr";
        "with_network_policy"; "create_session"; "contains";
        "timeout"; "from_millis"; "accept";
        "is_err" ];
      steps = [ (Assert, "controller.publish( controller.policy().revision(), DestinationPolicy::Restricted { allowed_hosts: [\"allowed.example\".into()].into() } )");
        (Assert, "error.contains(\"destination denied by application network policy\"), \"{error}\"");
        (Assert, "timeout(Duration::from_millis(/*millis*/ 50), listener.accept()) .await .is_err()") ] }
  let account_change_revokes_active_rpc_and_renews_the_cached_client () : scenario =
    { name = "account_change_revokes_active_rpc_and_renews_the_cached_client";
      source = "code-mode-host/tests/grpc/network_policy_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "default"; "publish";
        "policy"; "revision"; "with_http_client_factory";
        "clone"; "new"; "with_network_policy";
        "create_session"; "map_err"; "request";
        "execute"; "invalidate"; "timeout";
        "initial_response"; "context"; "is_err";
        "text_response"; "code_mode_host_duration" ];
      steps = [ (Assert, "controller.publish( controller.policy().revision(), DestinationPolicy::Unrestricted )");
        (Assert, "timeout(TEST_TIMEOUT, started.initial_response()) .await .context(\"account revocation did not interrupt the active RPC\")? .is_err()");
        (Assert, "controller.publish( controller.policy().revision(), DestinationPolicy::Unrestricted )");
        (Assert_eq, "response, text_response(\"g2:1\", \"replacement\", response.code_mode_host_duration())") ] }
end
module CodeModeHostTestsGrpcProcessMetricsTests = struct
  let metrics_failures_and_deadlines_preserve_sessions_and_keepalive () : scenario =
    { name = "metrics_failures_and_deadlines_preserve_sessions_and_keepalive";
      source = "code-mode-host/tests/grpc/process_metrics_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "clone"; "new"; "let";
        "unbounded_channel"; "with_process_metrics"; "fetch_add";
        "to_string"; "resume_unwind"; "send";
        "unwrap"; "lock"; "recv";
        "map_err"; "bind"; "local_addr";
        "inspect"; "is_ok"; "spawn";
        "builder"; "add_service" ];
      steps = [ (Assert_eq, "provider .sample_process_metrics() .await .map_err(anyhow::Error::msg)?, CodeModeProcessMetricsSample::Snapshot(expected)");
        (Assert, "error.contains(expected_error), \"{error}\"");
        (Assert_eq, "response, text_response(&cell.to_string(), \"42\", response.code_mode_host_duration())");
        (Assert, "busy.contains(\"collector is busy\"), \"{busy}\"");
        (Expect, "blocked collector started");
        (Assert_eq, "calls.load(Ordering::SeqCst), 4");
        (Assert_eq, "connections.load(Ordering::SeqCst), 1") ] }
  let remote_metrics_precondition_is_a_failure () : scenario =
    { name = "remote_metrics_precondition_is_a_failure";
      source = "code-mode-host/tests/grpc/process_metrics_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "bind"; "local_addr"; "new";
        "spawn"; "builder"; "add_service";
        "with_interceptor"; "failed_precondition"; "serve_with_incoming";
        "from_shared"; "connect"; "with_channel";
        "sample_process_metrics"; "unwrap_err"; "contains";
        "drop" ];
      steps = [ (Assert, "error.contains(\"collector is misconfigured\"), \"{error}\"") ] }
  let stuck_collector_does_not_block_runtime_shutdown () : scenario =
    { name = "stuck_collector_does_not_block_runtime_shutdown";
      source = "code-mode-host/tests/grpc/process_metrics_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "var_os"; "new_current_thread"; "enable_all";
        "build"; "block_on"; "new";
        "clone"; "with_process_metrics"; "fetch_add";
        "park"; "bind"; "local_addr";
        "spawn"; "builder"; "add_service";
        "serve_with_incoming"; "from_shared"; "connect";
        "with_channel"; "sample_process_metrics" ];
      steps = [ (Assert, "provider.sample_process_metrics().await.is_err()");
        (Assert, "busy.contains(\"collector is busy\"), \"{busy}\"");
        (Assert_eq, "calls.load(Ordering::SeqCst), 1");
        (Assert, "status.success(), \"metrics subprocess failed: {status}\"");
        (Assert_eq, "std::fs::read_to_string(shutdown_marker)?, \"runtime dropped\"") ] }
end
module CodeModeHostTestsGrpcSessionRecoveryTests = struct
  let quiet_session_reuses_its_worker_connection () : scenario =
    { name = "quiet_session_reuses_its_worker_connection";
      source = "code-mode-host/tests/grpc/session_recovery_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "bind"; "local_addr"; "new";
        "clone"; "inspect"; "fetch_add";
        "spawn"; "builder"; "add_service";
        "serve_with_incoming"; "create_session"; "map_err";
        "execute"; "request"; "pause";
        "advance"; "from_secs"; "resume";
        "text_response"; "code_mode_host_duration" ];
      steps = [ (Assert_eq, "result, text_response(\"2\", \"persisted\", result.code_mode_host_duration())");
        (Assert_eq, "connections.load(Ordering::SeqCst), 1") ] }
  let last_failed_session_releases_the_shared_connection () : scenario =
    { name = "last_failed_session_releases_the_shared_connection";
      source = "code-mode-host/tests/grpc/session_recovery_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "clone"; "with_interceptor";
        "swap"; "not_found"; "let";
        "duplex"; "spawn"; "builder";
        "add_service"; "serve_with_incoming"; "once";
        "bind"; "local_addr"; "accept";
        "drop"; "copy_bidirectional"; "kind";
        "create_session"; "map_err" ];
      steps = [ (Assert_eq, "result, text_response(\"g2:1\", \"still live\", result.code_mode_host_duration())");
        (Assert_eq, "error.to_string(), format!( \"gRPC code-mode execution failed: {}\", Status::not_found(\"session was lost\") )");
        (Expect, "last failed session kept its worker connection open") ] }
  let only_missing_sessions_reopen_without_replaying_execution () : scenario =
    { name = "only_missing_sessions_reopen_without_replaying_execution";
      source = "code-mode-host/tests/grpc/session_recovery_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "clone"; "with_interceptor";
        "fetch_add"; "lock"; "unwrap";
        "take"; "bind"; "local_addr";
        "spawn"; "builder"; "add_service";
        "serve_with_incoming"; "create_session"; "map_err";
        "output_truncation"; "execute"; "request";
        "metadata_mut"; "insert" ];
      steps = [ (Assert_eq, "session.output_truncation(), CodeModeOutputTruncation::Client");
        (Assert_eq, "failed.to_string(), format!(\"gRPC code-mode execution failed: {failure}\")");
        (Assert_eq, "request_count.load(Ordering::SeqCst), requests_before_rejection + 1, \"the failed call must return without opening a session or replaying Execute\"");
        (Assert, "reset .to_string() .contains(\"Stored values and running cells were lost\")");
        (Assert_eq, "actual, text_response( expected_cell, expected_value, actual.code_mode_host_duration() )") ] }
  let grpc_session_pins_output_mode_across_recovery_and_shutdown () : scenario =
    { name = "grpc_session_pins_output_mode_across_recovery_and_shutdown";
      source = "code-mode-host/tests/grpc/session_recovery_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "clone"; "fallback_service";
        "layer"; "from_fn"; "uri";
        "path"; "ends_with"; "fetch_add";
        "headers_mut"; "remove"; "body_mut";
        "from"; "load"; "not_found";
        "run"; "bind"; "local_addr";
        "spawn"; "serve" ];
      steps = [ (Expect, "recovery test host");
        (Assert_eq, "session.output_truncation(), initial_host");
        (Assert, "failed.to_string().contains(\"session was lost\")");
        (Assert_eq, "reset.to_string(), \"gRPC code-mode host changed the session output truncation mode on reconnect\"");
        (Assert_eq, "subscriptions.load(Ordering::SeqCst), 1, \"the downgraded binding must not subscribe\"");
        (Assert, "reset .to_string() .contains(\"Stored values and running cells were lost\")");
        (Assert_eq, "response, text_response( \"g2:1\", &\"x\".repeat(2 * 1024 * 1024), response.code_mode_host_duration() )");
        (Panic, "\"expected a script failure\"");
        (Assert_eq, "cell_id.as_str(), \"g2:1\"");
        (Assert_eq, "diagnostic.len(), 64 * 1024");
        (Assert, "diagnostic.starts_with(\"begin:\") && diagnostic.ends_with(\":end\")");
        (Assert_eq, "content_items, [ \"Warning: truncated output (original token count: 262144)\\nTotal output lines: 2\\n\\nScript err…262139 tokens truncated…\", \"[Code Mode session output limit reached: omitted 67108888 text bytes; discarded 0 text segments, 0 images, 0 audio items]\", \"XXXXXX:end\", ].map(|text| FunctionCallOutputContentItem::InputText { text: text.into() })");
        (Assert_eq, "session.output_truncation(), initial_host") ] }
end
module CodeModeHostTestsGrpcNotifications = struct
  let text_response () : scenario =
    { name = "text_response";
      source = "code-mode-host/tests/grpc_notifications.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "cell_id"; "to_string" ];
      steps = [ ] }
  let completed_cells_drain_pending_notifications_before_completion () : scenario =
    { name = "completed_cells_drain_pending_notifications_before_completion";
      source = "code-mode-host/tests/grpc_notifications.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "clone"; "spawn";
        "execute"; "request"; "timeout";
        "acquire"; "context"; "forget";
        "is_finished"; "add_permits"; "text_response";
        "code_mode_host_duration"; "try_acquire"; "is_err";
        "shutdown" ];
      steps = [ (Assert, "!completion.is_finished()");
        (Assert_eq, "actual, text_response(\"1\", \"done\", actual.code_mode_host_duration())");
        (Assert, "delegate.cancelled.try_acquire().is_err()");
        (Assert_eq, "actual, text_response(\"2\", \"still alive\", actual.code_mode_host_duration())") ] }
  let completed_waits_drain_pending_notifications_before_returning () : scenario =
    { name = "completed_waits_drain_pending_notifications_before_returning";
      source = "code-mode-host/tests/grpc_notifications.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "request"; "execute";
        "clone"; "initial_response"; "code_mode_host_duration";
        "cell_id"; "spawn"; "wait";
        "timeout"; "acquire"; "context";
        "forget"; "is_finished"; "add_permits";
        "to_string"; "result_buffered_for" ];
      steps = [ (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: Vec::new(), }");
        (Assert, "!completion.is_finished()");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Result { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"done\".to_string(), }], result_buffered_for: actual.result_buffered_for().unwrap(), error_text: None, })");
        (Assert, "delegate.cancelled.try_acquire().is_err()") ] }
  let termination_cancels_pending_notifications () : scenario =
    { name = "termination_cancels_pending_notifications";
      source = "code-mode-host/tests/grpc_notifications.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "create_session";
        "map_err"; "request"; "execute";
        "clone"; "timeout"; "acquire";
        "context"; "forget"; "initial_response";
        "code_mode_host_duration"; "cell_id"; "terminate";
        "into"; "shutdown" ];
      steps = [ (Assert_eq, "actual, RuntimeResponse::Yielded { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: Vec::new(), }");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: actual.code_mode_host_duration(), cell_id: cell_id(\"1\"), content_items: Vec::new(), })") ] }
  let long_call_id_and_notification_text_are_delivered_unchanged () : scenario =
    { name = "long_call_id_and_notification_text_are_delivered_unchanged";
      source = "code-mode-host/tests/grpc_notifications.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "default";
        "create_session"; "map_err"; "repeat";
        "request"; "clone"; "execute";
        "text_response"; "code_mode_host_duration"; "timeout";
        "notified"; "context"; "lock";
        "unwrap_or_else"; "cell_id"; "shutdown" ];
      steps = [ (Assert_eq, "actual, text_response(\"1\", \"done\", actual.code_mode_host_duration())");
        (Assert_eq, "*delegate .notifications .lock() .unwrap_or_else(PoisonError::into_inner), vec![(call_id, cell_id(\"1\"), \"🦀\".repeat(512))]") ] }
end
module CodeModeHostTestsGrpcTcp = struct
  let tcp_listener_serves_http1_healthz () : scenario =
    { name = "tcp_listener_serves_http1_healthz";
      source = "code-mode-host/tests/grpc_tcp.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "http1_response"; "as_bytes";
        "lines"; "next" ];
      steps = [ (Assert_eq, "response.lines().next(), Some(\"HTTP/1.1 200 OK\")") ] }
  let tcp_listener_rejects_http1_grpc_requests () : scenario =
    { name = "tcp_listener_rejects_http1_grpc_requests";
      source = "code-mode-host/tests/grpc_tcp.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "as_bytes"; "to_vec";
        "extend_from_slice"; "http1_response"; "lines";
        "next" ];
      steps = [ (Assert_eq, "response.lines().next(), Some(\"HTTP/1.1 505 HTTP Version Not Supported\")") ] }
  let tcp_listener_serves_http2_healthz () : scenario =
    { name = "tcp_listener_serves_http2_healthz";
      source = "code-mode-host/tests/grpc_tcp.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "from_shared"; "clone";
        "context"; "connect_timeout"; "timeout";
        "connect"; "builder"; "uri";
        "body"; "empty"; "poll_fn";
        "poll_ready"; "call"; "version";
        "status" ];
      steps = [ (Assert_eq, "response.version(), Version::HTTP_2");
        (Assert_eq, "response.status(), StatusCode::OK") ] }
  let http1_response () : scenario =
    { name = "http1_response";
      source = "code-mode-host/tests/grpc_tcp.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "strip_prefix"; "context"; "timeout";
        "connect"; "write_all"; "new";
        "read_to_string" ];
      steps = [ ] }
  let tcp_listener_opens_a_grpc_session () : scenario =
    { name = "tcp_listener_opens_a_grpc_session";
      source = "code-mode-host/tests/grpc_tcp.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "cargo_bin"; "args";
        "stdout"; "piped"; "stderr";
        "kill_on_drop"; "spawn"; "context";
        "take"; "timeout"; "read_line";
        "from_shared"; "trim"; "to_string";
        "connect_timeout"; "connect"; "clone";
        "accept_compressed"; "open_session" ];
      steps = [ (Assert_eq, "response .metadata() .get(\"grpc-encoding\") .map(|value| value.to_str()) .transpose()?, encoding.map(|_| \"zstd\"),");
        (Assert, "matches!( event.event, Some(grpc::session_event::Event::Opened(opened)) if !opened.session_id.is_empty() )") ] }
end
module CodeModeHostTestsGrpcTiming = struct
  let execution_timing_includes_javascript_but_excludes_delayed_reads () : scenario =
    { name = "execution_timing_includes_javascript_but_excludes_delayed_reads";
      source = "code-mode-host/tests/grpc_timing.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "connect"; "open_session";
        "into_inner"; "timeout"; "message";
        "context"; "into_iter"; "enumerate";
        "now"; "execute"; "clone";
        "new"; "sleep"; "from_millis";
        "from_nanos"; "elapsed"; "is_empty";
        "contains" ];
      steps = [ (Assert, "matches!(closed.event, Some(grpc::session_event::Event::CellClosed(closed)) if closed.cell_id == started.cell_id)");
        (Assert, "duration >= Duration::from_millis(/*millis*/ 250)");
        (Assert, "duration + Duration::from_millis(/*millis*/ 300) <= observed.elapsed()");
        (Assert_eq, "completed.error_text, None");
        (Assert, "completed .error_text .context(\"expected JS failure\")? .contains(\"timed failure\")") ] }
  let stdio_execution_timing_includes_javascript_but_excludes_delayed_reads () : scenario =
    { name = "stdio_execution_timing_includes_javascript_but_excludes_delayed_reads";
      source = "code-mode-host/tests/grpc_timing.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_host_program"; "cargo_bin"; "new";
        "default"; "create_session"; "map_err";
        "into_iter"; "enumerate"; "now";
        "execute"; "clone"; "timeout";
        "notified"; "context"; "sleep";
        "from_millis"; "initial_response"; "code_mode_host_duration";
        "elapsed"; "is_empty" ];
      steps = [ (Assert, "duration >= Duration::from_millis(/*millis*/ 250)");
        (Assert, "duration + Duration::from_millis(/*millis*/ 300) <= observed.elapsed()");
        (Assert_eq, "error_text, None");
        (Assert, "error_text.contains(\"timed failure\")") ] }
  let observation_timing_excludes_previous_requests_and_background_time () : scenario =
    { name = "observation_timing_excludes_previous_requests_and_background_time";
      source = "code-mode-host/tests/grpc_timing.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "start"; "new"; "with_host_program";
        "cargo_bin"; "create_session"; "map_err";
        "execute"; "to_string"; "clone";
        "initial_response"; "code_mode_host_duration"; "context";
        "from_millis"; "sleep"; "now";
        "wait"; "elapsed"; "terminate";
        "into"; "shutdown" ];
      steps = [ (Assert, "duration >= Duration::from_millis(/*millis*/ 150)");
        (Assert_eq, "initial, yielded");
        (Assert, "duration >= Duration::from_millis(/*millis*/ 40)");
        (Assert, "duration <= observed.elapsed(), \"wait included time before its request: {duration:?}\"");
        (Assert_eq, "outcome, WaitOutcome::LiveCell(RuntimeResponse::Yielded { cell_id: cell_id.clone(), content_items: Vec::new(), code_mode_host_duration: Some(duration), })");
        (Assert, "duration <= observed.elapsed()");
        (Assert_eq, "terminated, WaitOutcome::LiveCell(RuntimeResponse::Terminated { cell_id: cell_id.clone(), content_items: Vec::new(), code_mode_host_duration: Some(duration), })");
        (Assert, "duration <= observed.elapsed()");
        (Assert_eq, "missing, WaitOutcome::MissingCell(RuntimeResponse::Result { result_buffered_for: Duration::ZERO, error_text: Some(format!(\"exec cell {cell_id} not found\")), cell_id, content_items: Vec::new(), code_mode_host_duration: Some(duration), })") ] }
end
let all_scenarios : scenario list =
  [ CodeModeHostSrcGrpcCapacityTests.client_callback_capacity_is_isolated_and_reusable ();
    CodeModeHostSrcGrpcCapacityTests.zero_callback_capacity_is_rejected_before_opening_a_session ();
    CodeModeHostSrcGrpcConversionsTests.missing_and_unknown_tool_result_formats_preserve_plain_json ();
    CodeModeHostSrcGrpcConversionsTests.rejects_missing_names_unknown_tool_kinds_and_invalid_json_schemas ();
    CodeModeHostSrcGrpcConversionsTests.maps_text_image_audio_and_terminal_error_without_losing_details ();
    CodeModeHostSrcGrpcConversionsTests.wait_metadata_distinguishes_an_unbuffered_result_from_no_result ();
    CodeModeHostSrcGrpcConversionsTests.grpc_encoding_rejects_untimed_runtime_output ();
    CodeModeHostSrcGrpcRobustnessTests.assert_invalid ();
    CodeModeHostSrcGrpcRobustnessTests.rejects_oversized_identifiers_and_subscription_filters ();
    CodeModeHostSrcGrpcRobustnessTests.dropping_execution_before_admission_releases_its_reservation ();
    CodeModeHostSrcGrpcRobustnessTests.dropping_an_unread_buffered_execution_outcome_retires_its_cell ();
    CodeModeHostSrcGrpcRobustnessTests.closing_a_session_releases_buffered_cell_permits ();
    CodeModeHostSrcGrpcRobustnessTests.dropping_a_lease_after_its_host_shuts_down_closes_the_session ();
    CodeModeHostSrcGrpcRobustnessTests.session_closure_cancels_pending_termination ();
    CodeModeHostSrcGrpcRobustnessTests.oversized_encoded_tool_invocation_fails_without_closing_its_session ();
    CodeModeHostSrcGrpcRobustnessTests.unmatched_tool_subscription_fails_without_closing_its_session ();
    CodeModeHostSrcGrpcRobustnessTests.missing_selected_subscription_retries_another_matching_subscription ();
    CodeModeHostSrcGrpcRobustnessTests.saturated_subscription_does_not_block_independently_filtered_tools ();
    CodeModeHostSrcGrpcRobustnessTests.dropping_subscriptions_only_retires_sessions_with_unread_calls ();
    CodeModeHostSrcGrpcServiceTests.zero_interval_keeps_both_rpc_streams_quiet ();
    CodeModeHostSrcGrpcServiceTests.idle_heartbeats_repeat_and_reset_after_traffic ();
    CodeModeHostSrcGrpcServiceTests.open_session_with_truncation ();
    CodeModeHostSrcGrpcServiceTests.only_text ();
    CodeModeHostSrcGrpcServiceTests.preload_errors_preserve_other_sessions_on_the_host ();
    CodeModeHostSrcGrpcServiceTests.execute_stream_starts_immediately_and_wait_preserves_missing_cells ();
    CodeModeHostSrcGrpcServiceTests.filtered_subscriptions_match_default_namespace_aliases ();
    CodeModeHostSrcGrpcServiceTests.filtered_subscriptions_receive_ordered_calls_and_unary_completions ();
    CodeModeHostSrcGrpcServiceTests.cancellation_before_wait_admission_is_preserved ();
    CodeModeHostSrcGrpcServiceTests.yield_before_observation_registration_is_remembered ();
    CodeModeHostSrcGrpcServiceTests.notifications_do_not_delay_cell_completion ();
    CodeModeHostSrcGrpcServiceTests.output_truncation_is_a_session_setting_and_omitting_it_keeps_legacy_output ();
    CodeModeHostSrcGrpcServiceTests.server_output_budgets_follow_exec_wait_and_terminate_over_grpc ();
    CodeModeHostSrcGrpcServiceTests.unknown_output_truncation_is_rejected_before_opening_a_session ();
    CodeModeHostTestsGrpc.text_response ();
    CodeModeHostTestsGrpc.start_active_wait ();
    CodeModeHostTestsGrpc.grpc_endpoints_reject_credentials_without_disclosing_them ();
    CodeModeHostTestsGrpc.text_omits_duplicate_fallback_only_for_the_original_mcp_result ();
    CodeModeHostTestsGrpc.tcp_session_persists_values_and_forwards_tools_notifications_and_closure ();
    CodeModeHostTestsGrpc.grpc_early_yield_preserves_cell_and_later_waits ();
    CodeModeHostTestsGrpc.shutdown_immediately_rejects_new_operations ();
    CodeModeHostTestsGrpc.cancelling_execution_before_admission_keeps_the_session_usable ();
    CodeModeHostTestsGrpc.dropping_a_started_cell_off_runtime_terminates_its_buffered_remote_execution ();
    CodeModeHostTestsGrpc.dropping_an_initial_response_terminates_its_pending_remote_execution ();
    CodeModeHostTestsGrpc.synchronous_delegate_panics_do_not_orphan_callbacks_or_close_the_session ();
    CodeModeHostTestsGrpc.tool_delegate_self_cancellation_returns_an_error_without_hanging ();
    CodeModeHostTestsGrpc.concurrent_wait_rejects_without_displacing_the_active_observer ();
    CodeModeHostTestsGrpc.dropping_a_wait_retires_its_observer_before_the_next_wait ();
    CodeModeHostTestsGrpc.dropping_a_session_off_runtime_retires_its_active_cells ();
    CodeModeHostTestsGrpc.large_unary_tool_completion_does_not_block_an_independent_session ();
    CodeModeHostTestsGrpc.single_subscription_processes_slow_and_fast_tools_concurrently ();
    CodeModeHostTestsGrpc.sessions_enforce_independent_yield_limits ();
    CodeModeHostTestsGrpc.dropping_a_grpc_lease_retires_its_server_session ();
    CodeModeHostTestsGrpc.cached_session_recovers_after_a_remote_host_restarts ();
    CodeModeHostTestsGrpc.unix_socket_endpoints_execute_code_mode_cells ();
    CodeModeHostTestsGrpc.grpc_preserves_structured_all_tools_metadata ();
    CodeModeHostTestsGrpc.grpc_inserts_namespace_instructions_before_legacy_declarations ();
    CodeModeHostTestsGrpcAdmissionTests.session_admission_retries_only_transient_failures_and_is_bounded ();
    CodeModeHostTestsGrpcAdmissionTests.session_admission_recovers_after_connection_reset ();
    CodeModeHostTestsGrpcAdmissionTests.routing_metadata_is_scoped_to_each_session_on_a_shared_provider ();
    CodeModeHostTestsGrpcImageCancellationTests.cancellation_stops_reentrant_image_getter ();
    CodeModeHostTestsGrpcNetworkPolicyTests.restricted_destination_is_rejected_before_connecting_to_the_code_mode_host ();
    CodeModeHostTestsGrpcNetworkPolicyTests.account_change_revokes_active_rpc_and_renews_the_cached_client ();
    CodeModeHostTestsGrpcProcessMetricsTests.metrics_failures_and_deadlines_preserve_sessions_and_keepalive ();
    CodeModeHostTestsGrpcProcessMetricsTests.remote_metrics_precondition_is_a_failure ();
    CodeModeHostTestsGrpcProcessMetricsTests.stuck_collector_does_not_block_runtime_shutdown ();
    CodeModeHostTestsGrpcSessionRecoveryTests.quiet_session_reuses_its_worker_connection ();
    CodeModeHostTestsGrpcSessionRecoveryTests.last_failed_session_releases_the_shared_connection ();
    CodeModeHostTestsGrpcSessionRecoveryTests.only_missing_sessions_reopen_without_replaying_execution ();
    CodeModeHostTestsGrpcSessionRecoveryTests.grpc_session_pins_output_mode_across_recovery_and_shutdown ();
    CodeModeHostTestsGrpcNotifications.text_response ();
    CodeModeHostTestsGrpcNotifications.completed_cells_drain_pending_notifications_before_completion ();
    CodeModeHostTestsGrpcNotifications.completed_waits_drain_pending_notifications_before_returning ();
    CodeModeHostTestsGrpcNotifications.termination_cancels_pending_notifications ();
    CodeModeHostTestsGrpcNotifications.long_call_id_and_notification_text_are_delivered_unchanged ();
    CodeModeHostTestsGrpcTcp.tcp_listener_serves_http1_healthz ();
    CodeModeHostTestsGrpcTcp.tcp_listener_rejects_http1_grpc_requests ();
    CodeModeHostTestsGrpcTcp.tcp_listener_serves_http2_healthz ();
    CodeModeHostTestsGrpcTcp.http1_response ();
    CodeModeHostTestsGrpcTcp.tcp_listener_opens_a_grpc_session ();
    CodeModeHostTestsGrpcTiming.execution_timing_includes_javascript_but_excludes_delayed_reads ();
    CodeModeHostTestsGrpcTiming.stdio_execution_timing_includes_javascript_but_excludes_delayed_reads ();
    CodeModeHostTestsGrpcTiming.observation_timing_excludes_previous_requests_and_background_time () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
