(* Completeness deepening round 13 (2026-12-24, tools
   line): test-layer semantic 1:1 bodies for
   code-mode (47 occurrences).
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
let bodied_occurrences = 47
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)
module CodeModeSrcGrpcSessionCallbacksTests = struct
  let missing_invocation_completion_racing_cancellation_preserves_session () : scenario =
    { name = "missing_invocation_completion_racing_cancellation_preserves_session";
      source = "code-mode/src/grpc_session/callbacks_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "clone";
        "service_fn";
        "cancel";
        "not_found";
        "into_http";
        "session";
        "complete_tool_call";
        "to_string";
        "from";
        "require_open" ];
      steps = [ (Assert_eq, "session.require_open(), Ok(())") ] }
  let tool_call_heartbeats_do_not_enter_callback_admission () : scenario =
    { name = "tool_call_heartbeats_do_not_enter_callback_admission";
      source = "code-mode/src/grpc_session/callbacks_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "service_fn";
        "session";
        "clone";
        "default";
        "handle_tool_call";
        "to_string" ];
      steps = [ (Panic, "\"heartbeat must not send an RPC\"");
        (Assert_eq, "session.handle_tool_call(heartbeat.clone()), Ok(())");
        (Assert_eq, "session.handle_tool_call(grpc::ToolCall { invocation_id: \"not-a-heartbeat\".to_string(), ..heartbeat }), Err(\"gRPC code-mode heartbeat carried a tool invocation\".to_string())") ] }
  let cancelled_completion_does_not_wait_for_delivery_capacity () : scenario =
    { name = "cancelled_completion_does_not_wait_for_delivery_capacity";
      source = "code-mode/src/grpc_session/callbacks_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "service_fn";
        "internal";
        "into_http";
        "session";
        "acquire_many";
        "expect";
        "complete_tool_call";
        "to_string";
        "clone";
        "from";
        "pin";
        "poll";
        "as_mut";
        "is_pending";
        "cancel";
        "require_open" ];
      steps = [ (Expect, "fill delivery window");
        (Assert, "futures::poll!(completion.as_mut()).is_pending()");
        (Assert_eq, "session.require_open(), Ok(())") ] }
  let shutdown_is_ordered_with_session_failure () : scenario =
    { name = "shutdown_is_ordered_with_session_failure";
      source = "code-mode/src/grpc_session/callbacks_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "clone";
        "service_fn";
        "notify_one";
        "notified";
        "builder";
        "header";
        "body";
        "from_static";
        "expect";
        "session";
        "request_shutdown";
        "timeout";
        "from_secs";
        "fail";
        "to_string";
        "is_cancelled";
        "wait_for_watch" ];
      steps = [ (Expect, "close response");
        (Expect, "CloseSession started");
        (Assert, "!closing.stopped.is_cancelled()");
        (Assert_eq, "wait_for_watch(result).await, Ok(())");
        (Assert, "failed.stopped.is_cancelled()");
        (Assert_eq, "wait_for_watch(failed.request_shutdown()).await, Ok(())") ] }
end
module CodeModeSrcGrpcSessionCompletionTests = struct
  let completion_size_includes_the_protobuf_envelope () : scenario =
    { name = "completion_size_includes_the_protobuf_envelope";
      source = "code-mode/src/grpc_session/completion_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat";
        "to_vec";
        "expect";
        "len";
        "request_with_maximum";
        "from";
        "matches";
        "contains" ];
      steps = [ (Expect, "valid JSON");
        (Assert, "matches!( completion.outcome, Some(grpc::complete_tool_call_request::Outcome::Failed(grpc::ToolCallFailed { message, })) if message.contains(\"encoded bytes exceeds the gRPC message limit\") )") ] }
  let delegate_errors_larger_than_64_kib_are_preserved () : scenario =
    { name = "delegate_errors_larger_than_64_kib_are_preserved";
      source = "code-mode/src/grpc_session/completion_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat";
        "request";
        "clone" ];
      steps = [ (Panic, "\"expected a failed tool completion\"");
        (Assert_eq, "failure.message, error") ] }
  let completion_at_exact_message_limit_is_accepted () : scenario =
    { name = "completion_at_exact_message_limit_is_accepted";
      source = "code-mode/src/grpc_session/completion_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "json";
        "request";
        "clone";
        "request_with_maximum";
        "encoded_len" ];
      steps = [ (Assert_eq, "actual, expected") ] }
end
module CodeModeSrcGrpcSessionConversionTests = struct
  let execute_request_preserves_tool_schemas_namespaces_and_limits () : scenario =
    { name = "execute_request_preserves_tool_schemas_namespaces_and_limits";
      source = "code-mode/src/grpc_session/conversion_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string";
        "into";
        "namespaced";
        "json";
        "search";
        "text";
        "execute_request";
        "to_vec" ];
      steps = [ (Assert_eq, "execute_request(\"session\", \"execution\".to_string(), request), Ok(grpc::ExecuteRequest { catalog_revision: None, session_id: \"session\".to_string(), execution_id: \"execution\".to_string(), tool_call_id: \"outer\".to_string(), source: \"text('hello')\".to_string(), namespace_instructions: [(\"work\".into(), \"Shared guidance.\".into())].into(), enabled_tools: vec![grpc::ToolDefinition { name: \"search\".to_string(), tool_name: Some(grpc::ToolName { name: \"search\".to_string(), namespace: Some(\"work\".to_string()), }), description: \"search the workspace\".to_string(), kind: grpc::ToolKind::Freeform as i32, signature: Some(\"search(input: string): Promise<string>;\".to_string()), input_schema_json: Some(br#\"{\"type\":\"object\"}\"#.to_vec()), output_schema_json: Some(br#\"{\"type\":\"string\"}\"#.to_vec()), }], yield_time_ms: Some(25), max_output_tokens: Some(128), })") ] }
  let older_hosts_receive_inline_guidance_in_both_catalog_formats () : scenario =
    { name = "older_hosts_receive_inline_guidance_in_both_catalog_formats";
      source = "code-mode/src/grpc_session/conversion_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "namespaced";
        "definition";
        "work__files";
        "into";
        "augment_tool_definition";
        "execute_request";
        "text";
        "unwrap";
        "inline_namespace_instructions";
        "is_empty";
        "starts_with" ];
      steps = [ (Assert, "request.namespace_instructions.is_empty()");
        (Assert_eq, "request.enabled_tools[0].description, \"Read files\\n\\nShared guidance.\"");
        (Assert, "request.enabled_tools[1] .description .starts_with(\"Read messages\\n\\nShared guidance.\\n\\nexec tool declaration:\")") ] }
  let tool_call_decodes_structured_input_and_namespace () : scenario =
    { name = "tool_call_decodes_structured_input_and_namespace";
      source = "code-mode/src/grpc_session/conversion_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string";
        "to_vec";
        "tool_call";
        "new";
        "namespaced";
        "json" ];
      steps = [ (Assert_eq, "tool_call(call), Ok(CodeModeNestedToolCall { cell_id: CellId::new(\"cell\".to_string()), runtime_tool_call_id: \"runtime-call\".to_string(), tool_name: ToolName::namespaced(\"work\", \"search\"), tool_kind: CodeModeToolKind::Function, input: Some(json!({\"query\": \"hello\"})), })") ] }
  let runtime_response_decodes_mixed_content_items () : scenario =
    { name = "runtime_response_decodes_mixed_content_items";
      source = "code-mode/src/grpc_session/conversion_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string";
        "runtime_response";
        "new" ];
      steps = [ (Assert_eq, "runtime_response(outcome), Ok(RuntimeResponse::Result { code_mode_host_duration: Some(Duration::ZERO), cell_id: CellId::new(\"cell\".to_string()), content_items: vec![ FunctionCallOutputContentItem::InputText { text: \"hello\".to_string(), }, FunctionCallOutputContentItem::InputImage { image_url: \"data:image/png;base64,AA==\".to_string(), detail: Some(ImageDetail::Original), }, FunctionCallOutputContentItem::InputAudio { audio_url: \"data:audio/wav;base64,AA==\".to_string(), }, ], result_buffered_for: Duration::ZERO, error_text: Some(\"warning\".to_string()), })") ] }
  let wait_outcome_preserves_missing_cell_state () : scenario =
    { name = "wait_outcome_preserves_missing_cell_state";
      source = "code-mode/src/grpc_session/conversion_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string";
        "new";
        "wait_outcome" ];
      steps = [ (Assert_eq, "wait_outcome(tonic::Response::new(response)), Ok(WaitOutcome::MissingCell(RuntimeResponse::Terminated { code_mode_host_duration: Some(Duration::ZERO), cell_id: CellId::new(\"missing\".to_string()), content_items: Vec::new(), }))") ] }
  let oversized_response_cell_ids_are_rejected () : scenario =
    { name = "oversized_response_cell_ids_are_rejected";
      source = "code-mode/src/grpc_session/conversion_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat";
        "new";
        "runtime_response" ];
      steps = [ (Assert_eq, "runtime_response(response), Err(format!( \"gRPC code-mode host returned cell ID exceeding {} bytes\", grpc::MAX_IDENTIFIER_BYTES ))") ] }
  let invalid_output_enums_and_missing_oneofs_are_rejected () : scenario =
    { name = "invalid_output_enums_and_missing_oneofs_are_rejected";
      source = "code-mode/src/grpc_session/conversion_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string";
        "runtime_response";
        "is_err";
        "wait_outcome";
        "new" ];
      steps = [ (Assert, "runtime_response(invalid_image).is_err()");
        (Assert, "wait_outcome(tonic::Response::new(grpc::WaitResponse { state: None })).is_err()") ] }
  let host_timing_preserves_zero_and_nanosecond_precision () : scenario =
    { name = "host_timing_preserves_zero_and_nanosecond_precision";
      source = "code-mode/src/grpc_session/conversion_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string";
        "new";
        "from_nanos";
        "runtime_response";
        "clone";
        "as_ref";
        "wait_outcome" ];
      steps = [ (Assert_eq, "runtime_response(outcome.clone()).as_ref(), Ok(&expected)");
        (Assert_eq, "wait_outcome(tonic::Response::new(grpc::WaitResponse { state: Some(grpc::wait_response::State::LiveCell(outcome)), })), Ok(WaitOutcome::LiveCell(expected))") ] }
  let completed_wait_reads_optional_buffered_duration_from_response_metadata () : scenario =
    { name = "completed_wait_reads_optional_buffered_duration_from_response_metadata";
      source = "code-mode/src/grpc_session/conversion_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new";
        "to_string";
        "default";
        "metadata_mut";
        "insert";
        "parse";
        "unwrap";
        "wait_outcome";
        "result_buffered_for";
        "from_nanos" ];
      steps = [ (Assert_eq, "wait.result_buffered_for(), Some(Duration::from_nanos(expected_ns))") ] }
end
module CodeModeSrcGrpcSessionDeadlineTests = struct
  let stalled_transport_fails_after_its_deadline () : scenario =
    { name = "stalled_transport_fails_after_its_deadline";
      source = "code-mode/src/grpc_session/deadline_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "spawn";
        "enforce";
        "yield_now";
        "advance";
        "from_secs";
        "matches";
        "expect" ];
      steps = [ (Assert, "matches!( task.await.expect(\"deadline task\"), Err(RequestError::TimedOut(message)) if message == \"gRPC code-mode host timed out waiting for termination response\" )");
        (Expect, "deadline task") ] }
  let requested_runtime_duration_is_added_to_the_transport_deadline () : scenario =
    { name = "requested_runtime_duration_is_added_to_the_transport_deadline";
      source = "code-mode/src/grpc_session/deadline_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "spawn";
        "enforce";
        "from_secs";
        "yield_now";
        "advance";
        "is_finished";
        "matches";
        "expect" ];
      steps = [ (Assert, "!task.is_finished()");
        (Assert, "matches!( task.await.expect(\"deadline task\"), Err(RequestError::TimedOut(_)) )");
        (Expect, "deadline task") ] }
  let default_execution_yield_and_grace_extend_the_outcome_deadline () : scenario =
    { name = "default_execution_yield_and_grace_extend_the_outcome_deadline";
      source = "code-mode/src/grpc_session/deadline_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "from_millis";
        "saturating_add";
        "from_secs";
        "spawn";
        "enforce";
        "yield_now";
        "advance";
        "is_finished";
        "matches";
        "expect" ];
      steps = [ (Assert, "!task.is_finished()");
        (Assert, "matches!( task.await.expect(\"execution outcome deadline task\"), Err(RequestError::TimedOut(message)) if message == \"gRPC code-mode host timed out waiting for execution outcome response\" )");
        (Expect, "execution outcome deadline task") ] }
  let transport_status_is_preserved () : scenario =
    { name = "transport_status_is_preserved";
      source = "code-mode/src/grpc_session/deadline_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "enforce";
        "not_found";
        "code";
        "message" ];
      steps = [ (Assert_eq, "error.code(), tonic::Code::NotFound");
        (Assert_eq, "error.message(), \"missing\"");
        (Panic, "\"expected the original gRPC status\"") ] }
  let transport_status_messages_are_bounded_at_utf8_boundaries () : scenario =
    { name = "transport_status_messages_are_bounded_at_utf8_boundaries";
      source = "code-mode/src/grpc_session/deadline_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "startup";
        "internal";
        "repeat";
        "expect_err";
        "len";
        "starts_with";
        "ends_with" ];
      steps = [ (Assert, "error.len() <= MAX_ERROR_BYTES");
        (Assert, "error.starts_with(\"gRPC code-mode session opening failed:\")");
        (Assert, "error.ends_with(\"...\")") ] }
  let stalled_channel_acquisition_times_out_and_remains_retryable () : scenario =
    { name = "stalled_channel_acquisition_times_out_and_remains_retryable";
      source = "code-mode/src/grpc_session/deadline_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "clone";
        "spawn";
        "startup";
        "get_or_try_init";
        "copied";
        "yield_now";
        "advance";
        "from_secs";
        "expect";
        "to_string" ];
      steps = [ (Assert_eq, "stalled.await.expect(\"channel connection task\"), Err(\"gRPC code-mode host timed out waiting for transport connection response\".to_string())");
        (Expect, "channel connection task");
        (Assert_eq, "startup(\"transport connection\", async { channel .get_or_try_init(|| async { Ok::<_, String>(42usize) }) .await .copied() }) .await, Ok(42)") ] }
end
module CodeModeSrcGrpcSessionGenerationTests = struct
  let first_generation_preserves_existing_cell_ids () : scenario =
    { name = "first_generation_preserves_existing_cell_ids";
      source = "code-mode/src/grpc_session/generation_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new";
        "to_string";
        "public_cell_id";
        "remote_cell_id" ];
      steps = [ (Assert_eq, "public_cell_id(/*generation*/ 1, &cell_id), cell_id");
        (Assert_eq, "remote_cell_id(/*generation*/ 1, &cell_id), Ok(cell_id)") ] }
  let first_generation_preserves_opaque_cell_ids_that_resemble_generation_prefixes () : scenario =
    { name = "first_generation_preserves_opaque_cell_ids_that_resemble_generation_prefixes";
      source = "code-mode/src/grpc_session/generation_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new";
        "to_string";
        "public_cell_id";
        "remote_cell_id" ];
      steps = [ (Assert_eq, "public_cell_id(/*generation*/ 1, &cell_id), cell_id");
        (Assert_eq, "remote_cell_id(/*generation*/ 1, &cell_id), Ok(cell_id)") ] }
  let later_generations_prefix_public_ids_and_strip_wire_ids () : scenario =
    { name = "later_generations_prefix_public_ids_and_strip_wire_ids";
      source = "code-mode/src/grpc_session/generation_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new";
        "to_string";
        "public_cell_id";
        "remote_cell_id" ];
      steps = [ (Assert_eq, "public_cell_id(/*generation*/ 2, &wire_id), public_id");
        (Assert_eq, "remote_cell_id(/*generation*/ 2, &public_id), Ok(wire_id)") ] }
  let stale_generation_ids_are_rejected_after_reconnection () : scenario =
    { name = "stale_generation_ids_are_rejected_after_reconnection";
      source = "code-mode/src/grpc_session/generation_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string";
        "repeat";
        "remote_cell_id";
        "new" ];
      steps = [ (Assert_eq, "remote_cell_id(/*generation*/ 2, &CellId::new(cell_id)), Err(\"cell belongs to a stale code-mode host generation\".to_string())") ] }
  let reconnect_maps_every_delegate_callback_to_its_generation () : scenario =
    { name = "reconnect_maps_every_delegate_callback_to_its_generation";
      source = "code-mode/src/grpc_session/generation_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "default";
        "clone";
        "to_string";
        "plain";
        "json";
        "invoke_tool";
        "from";
        "notify";
        "cell_closed";
        "lock";
        "expect" ];
      steps = [ (Assert_eq, "delegate .invoke_tool(invocation.clone(), CancellationToken::new()) .await, Ok(CodeModeToolResult::from(json!({ \"ok\": true })))");
        (Assert_eq, "delegate .notify( \"outer-call\".to_string(), wire_id.clone(), \"notice\".to_string(), CancellationToken::new(), ) .await, Ok(())");
        (Assert_eq, "*recording.calls.lock().expect(\"calls lock\"), vec![CodeModeNestedToolCall { cell_id: public_id.clone(), ..invocation }]");
        (Expect, "calls lock");
        (Assert_eq, "*recording.notifications.lock().expect(\"notifications lock\"), vec![( \"outer-call\".to_string(), public_id.clone(), \"notice\".to_string() )]");
        (Expect, "notifications lock");
        (Assert_eq, "*recording.closed.lock().expect(\"closed cells lock\"), vec![public_id]");
        (Expect, "closed cells lock") ] }
  let reconnected_execution_maps_started_and_initial_response_ids () : scenario =
    { name = "reconnected_execution_maps_started_and_initial_response_ids";
      source = "code-mode/src/grpc_session/generation_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let";
        "channel";
        "new";
        "to_string";
        "clone";
        "from_future";
        "store";
        "expect";
        "public_started_cell";
        "yield_now";
        "load";
        "send";
        "initial_response" ];
      steps = [ (Expect, "receive initial response");
        (Assert_eq, "started.cell_id, public_id");
        (Assert, "!claimed.load(Ordering::Acquire)");
        (Expect, "send initial response");
        (Assert_eq, "started.initial_response().await, Ok(RuntimeResponse::Result { code_mode_host_duration: None, cell_id: public_id, content_items: vec![FunctionCallOutputContentItem::InputText { text: \"result\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, })") ] }
  let reconnected_wait_maps_live_and_missing_outcomes () : scenario =
    { name = "reconnected_wait_maps_live_and_missing_outcomes";
      source = "code-mode/src/grpc_session/generation_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new";
        "to_string";
        "public_wait_outcome";
        "clone" ];
      steps = [ (Assert_eq, "public_wait_outcome(/*generation*/ 2, WaitOutcome::LiveCell(yielded)), WaitOutcome::LiveCell(RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: public_id.clone(), content_items: Vec::new(), })");
        (Assert_eq, "public_wait_outcome(/*generation*/ 2, WaitOutcome::MissingCell(terminated)), WaitOutcome::MissingCell(RuntimeResponse::Terminated { code_mode_host_duration: None, cell_id: public_id, content_items: Vec::new(), })") ] }
  let cell_id_remapping_preserves_code_mode_host_duration () : scenario =
    { name = "cell_id_remapping_preserves_code_mode_host_duration";
      source = "code-mode/src/grpc_session/generation_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new";
        "to_string";
        "from_nanos";
        "clone";
        "from_future";
        "public_started_cell";
        "initial_response";
        "as_ref";
        "public_wait_outcome" ];
      steps = [ (Assert_eq, "public_started_cell(/*generation*/ 2, started) .initial_response() .await .as_ref(), Ok(&expected),");
        (Assert_eq, "public_wait_outcome(/*generation*/ 2, WaitOutcome::LiveCell(response)), WaitOutcome::LiveCell(expected),") ] }
end
module CodeModeSrcGrpcSessionStateTests = struct
  let callbacks_use_their_execution_delegate_before_cell_admission () : scenario =
    { name = "callbacks_use_their_execution_delegate_before_cell_admission";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "new";
        "iter";
        "enumerate";
        "begin_execution";
        "request";
        "to_string";
        "clone";
        "unwrap";
        "tool_call";
        "admit_invocation";
        "ptr_eq";
        "notification";
        "admit_notification";
        "drop";
        "close";
        "strong_count" ];
      steps = [ (Panic, "\"callback should be admitted before the execute response\"");
        (Assert, "Arc::ptr_eq(&actual, delegate)");
        (Panic, "\"notification should be admitted before the execute response\"");
        (Assert, "Arc::ptr_eq(&actual, delegate)");
        (Assert_eq, "Arc::strong_count(&delegate), 1") ] }
  let cell_closure_drains_notifications_and_cancels_tool_callbacks () : scenario =
    { name = "cell_closure_drains_notifications_and_cancels_tool_callbacks";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "admit_invocation";
        "tool_call";
        "admit_notification";
        "notification";
        "close_cell";
        "to_string";
        "is_none";
        "is_cancelled";
        "admit_execution";
        "matches";
        "mark_execution_ready";
        "finish_notification";
        "map" ];
      steps = [ (Expect, "register execution");
        (Expect, "accept early invocation");
        (Panic, "\"first callback was not admitted\"");
        (Expect, "admit notification");
        (Panic, "\"notification was not admitted\"");
        (Assert, "state .close_cell(grpc::CellClosed { execution_id: \"execution\".to_string(), cell_id: \"cell\".to_string(), final_tool_call_sequence: 3, }) .expect(\"record cell closure\") .is_none()");
        (Expect, "record cell closure");
        (Assert, "first_cancellation.is_cancelled()");
        (Assert, "!notification_cancellation.is_cancelled()");
        (Expect, "admit started cell");
        (Assert, "matches!( state .admit_invocation(&tool_call(\"execution\", /*invocation_id*/ 2)) .expect(\"reject invocation for a closed cell\"), CallbackAdmission::Closed )");
        (Expect, "reject invocation for a closed cell");
        (Assert, "state .mark_execution_ready(\"execution\") .expect(\"claim started cell\") .is_none()");
        (Expect, "claim started cell");
        (Assert_eq, "state .finish_notification(\"execution\") .map(|(cell_id, _)| cell_id), Some(CellId::new(\"cell\".to_string()))");
        (Assert, "notification_cancellation.is_cancelled()") ] }
  let cell_closure_waits_until_the_started_cell_is_claimed () : scenario =
    { name = "cell_closure_waits_until_the_started_cell_is_claimed";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "close_cell";
        "to_string";
        "is_none";
        "admit_execution";
        "mark_execution_ready";
        "map" ];
      steps = [ (Expect, "register execution");
        (Assert, "state .close_cell(grpc::CellClosed { execution_id: \"execution\".to_string(), cell_id: \"cell\".to_string(), final_tool_call_sequence: 0, }) .expect(\"record early cell closure\") .is_none()");
        (Expect, "record early cell closure");
        (Expect, "admit started cell");
        (Assert_eq, "state .mark_execution_ready(\"execution\") .map(|cell| cell.map(|(cell_id, _)| cell_id)) .expect(\"claim started cell\"), Some(CellId::new(\"cell\".to_string()))");
        (Expect, "claim started cell") ] }
  let oversized_cell_ids_are_rejected_before_admission () : scenario =
    { name = "oversized_cell_ids_are_rejected_before_admission";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "admit_execution";
        "repeat";
        "remove_execution";
        "is_none" ];
      steps = [ (Expect, "register execution");
        (Assert_eq, "state.admit_execution(\"execution\", &\"x\".repeat(grpc::MAX_IDENTIFIER_BYTES + 1)), Err(format!( \"gRPC code-mode host returned cell ID exceeding {} bytes\", grpc::MAX_IDENTIFIER_BYTES ))");
        (Assert, "state.remove_execution(\"execution\").is_none()") ] }
  let callbacks_cannot_claim_another_executions_cell () : scenario =
    { name = "callbacks_cannot_claim_another_executions_cell";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "admit_invocation";
        "tool_call";
        "to_string";
        "err";
        "clone";
        "admit_notification";
        "notification";
        "close_cell";
        "admit_execution" ];
      steps = [ (Expect, "register first execution");
        (Expect, "register second execution");
        (Expect, "allow the first execution to claim its cell");
        (Assert_eq, "state .admit_invocation(&tool_call(\"second\", /*invocation_id*/ 2)) .err(), Some(expected.clone())");
        (Assert_eq, "state .admit_notification(&notification(\"second\", /*notification_id*/ 1)) .err(), Some(expected.clone())");
        (Assert_eq, "state .close_cell(grpc::CellClosed { execution_id: \"second\".to_string(), cell_id: \"cell\".to_string(), final_tool_call_sequence: 0, }) .err(), Some(expected.clone())");
        (Assert_eq, "state.admit_execution(\"second\", \"cell\"), Err(expected)") ] }
  let abandonment_before_start_ignores_later_cell_closure () : scenario =
    { name = "abandonment_before_start_ignores_later_cell_closure";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "remove_execution";
        "is_none";
        "close_cell";
        "to_string";
        "close";
        "is_empty" ];
      steps = [ (Expect, "register execution");
        (Assert, "state.remove_execution(\"execution\").is_none()");
        (Assert, "state .close_cell(grpc::CellClosed { execution_id: \"execution\".to_string(), cell_id: \"cell\".to_string(), final_tool_call_sequence: 0, }) .expect(\"ignore closure for abandoned execution\") .is_none()");
        (Expect, "ignore closure for abandoned execution");
        (Assert, "state.close(/*failure*/ None).is_empty()") ] }
  let abandonment_revokes_callbacks_and_ignores_late_events () : scenario =
    { name = "abandonment_revokes_callbacks_and_ignores_late_events";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "admit_invocation";
        "tool_call";
        "remove_execution";
        "map";
        "to_string";
        "is_cancelled";
        "matches";
        "close_cell";
        "is_none";
        "close";
        "is_empty" ];
      steps = [ (Expect, "register execution");
        (Expect, "admit callback before execution starts");
        (Panic, "\"invocation was not admitted\"");
        (Assert_eq, "state .remove_execution(\"execution\") .map(|(cell_id, _)| cell_id), Some(CellId::new(\"cell\".to_string()))");
        (Assert, "invocation.is_cancelled()");
        (Assert, "matches!( state .admit_invocation(&tool_call(\"execution\", /*invocation_id*/ 2)) .expect(\"reject delayed tool invocation\"), CallbackAdmission::Closed )");
        (Expect, "reject delayed tool invocation");
        (Assert, "state .close_cell(grpc::CellClosed { execution_id: \"execution\".to_string(), cell_id: \"cell\".to_string(), final_tool_call_sequence: 1, }) .expect(\"ignore delayed cell closure\") .is_none()");
        (Expect, "ignore delayed cell closure");
        (Assert, "state.close(/*failure*/ None).is_empty()") ] }
  let invocation_cancellation_revokes_delegate_and_late_completion () : scenario =
    { name = "invocation_cancellation_revokes_delegate_and_late_completion";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "admit_execution";
        "mark_execution_ready";
        "tool_call";
        "admit_invocation";
        "cancel_invocation";
        "is_cancelled";
        "finish_invocation";
        "close_cell";
        "to_string";
        "map" ];
      steps = [ (Expect, "register execution");
        (Expect, "admit execution");
        (Expect, "claim execution");
        (Expect, "accept invocation");
        (Panic, "\"invocation was not admitted\"");
        (Expect, "cancel invocation");
        (Assert, "cancellation.is_cancelled()");
        (Assert_eq, "state .close_cell(grpc::CellClosed { execution_id: \"execution\".to_string(), cell_id: \"cell\".to_string(), final_tool_call_sequence: 1, }) .map(|cell| cell.map(|(cell_id, _)| cell_id)) .expect(\"close cell\"), Some(CellId::new(\"cell\".to_string()))");
        (Expect, "close cell") ] }
  let duplicate_invocation_ids_are_rejected () : scenario =
    { name = "duplicate_invocation_ids_are_rejected";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "admit_execution";
        "tool_call";
        "admit_invocation";
        "finish_invocation";
        "is_err" ];
      steps = [ (Expect, "register execution");
        (Expect, "admit execution");
        (Expect, "accept invocation");
        (Assert, "state.admit_invocation(&invocation).is_err()") ] }
  let tool_callbacks_must_match_the_executions_enabled_tools () : scenario =
    { name = "tool_callbacks_must_match_the_executions_enabled_tools";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "tool_call";
        "to_string";
        "matches";
        "admit_invocation";
        "require_open" ];
      steps = [ (Expect, "register execution");
        (Assert, "matches!( state.admit_invocation(&disabled), Ok(CallbackAdmission::Rejected(error)) if error == \"code-mode tool hidden is not enabled for this execution\" )");
        (Assert, "matches!( state.admit_invocation(&wrong_namespace), Ok(CallbackAdmission::Rejected(_)) )");
        (Assert, "matches!( state.admit_invocation(&wrong_kind), Ok(CallbackAdmission::Rejected(_)) )");
        (Assert, "matches!( state.admit_invocation(&explicit_default_namespace), Ok(CallbackAdmission::Active(..)) )");
        (Assert_eq, "state.require_open(), Ok(())") ] }
  let execution_call_ids_must_be_bounded () : scenario =
    { name = "execution_call_ids_must_be_bounded";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "request";
        "clear";
        "begin_execution";
        "new";
        "to_string";
        "repeat";
        "remove_execution";
        "is_none" ];
      steps = [ (Assert_eq, "state.begin_execution(&empty, Arc::new(NoopCodeModeSessionDelegate)), Err(\"gRPC code-mode host returned an empty tool call ID\".to_string())");
        (Assert_eq, "state.begin_execution(&oversized, Arc::new(NoopCodeModeSessionDelegate)), Err(format!( \"gRPC code-mode host returned tool call ID exceeding {} bytes\", grpc::MAX_TOOL_CALL_ID_BYTES ))");
        (Assert, "state.remove_execution(\"execution\").is_none()") ] }
  let notification_call_ids_must_match_their_execution () : scenario =
    { name = "notification_call_ids_must_match_their_execution";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "notification";
        "repeat";
        "admit_notification";
        "err";
        "to_string";
        "matches" ];
      steps = [ (Expect, "register execution");
        (Assert_eq, "state.admit_notification(&oversized).err(), Some(format!( \"gRPC code-mode host returned notification call ID exceeding {} bytes\", grpc::MAX_TOOL_CALL_ID_BYTES ))");
        (Assert_eq, "state.admit_notification(&mismatched).err(), Some(\"code-mode notification call ID does not match its execution\".to_string())");
        (Assert, "matches!( state.admit_notification(&notification(\"execution\", /*notification_id*/ 3)), Ok(CallbackAdmission::Active(..)) )") ] }
  let malformed_callback_ids_are_rejected_before_retention () : scenario =
    { name = "malformed_callback_ids_are_rejected_before_retention";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "tool_call";
        "to_string";
        "admit_invocation";
        "err";
        "cancel_invocation";
        "repeat";
        "notification";
        "admit_notification";
        "matches" ];
      steps = [ (Expect, "register execution");
        (Assert_eq, "state.admit_invocation(&invalid_invocation).err(), Some(\"code-mode tool invocation ID must be a UUID\".to_string())");
        (Assert_eq, "state.cancel_invocation(\"not-a-uuid\"), Err(\"code-mode tool invocation ID must be a UUID\".to_string())");
        (Assert_eq, "state.cancel_invocation(&\"x\".repeat(grpc::MAX_IDENTIFIER_BYTES + 1)), Err(\"code-mode tool invocation ID must be a UUID\".to_string())");
        (Assert_eq, "state.admit_notification(&invalid_notification).err(), Some(\"code-mode notification ID must be a UUID\".to_string())");
        (Expect, "remember valid cancellation");
        (Assert, "matches!( state.admit_invocation(&invocation), Ok(CallbackAdmission::Cancelled) )") ] }
  let notifications_and_tools_share_the_pending_delegate_limit () : scenario =
    { name = "notifications_and_tools_share_the_pending_delegate_limit";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "matches";
        "admit_notification";
        "notification";
        "admit_invocation";
        "tool_call";
        "require_open";
        "finish_notification";
        "is_none" ];
      steps = [ (Expect, "register execution");
        (Assert, "matches!( state.admit_notification(&notification(\"execution\", index as u128 + 1)), Ok(CallbackAdmission::Active(..)) )");
        (Assert, "matches!( state.admit_notification(&notification(\"execution\", /*notification_id*/ 2_000)), Ok(CallbackAdmission::Rejected(error)) if error == \"code-mode host exceeded its pending delegate callback limit\" )");
        (Assert, "matches!( state.admit_invocation(&tool_call(\"execution\", /*invocation_id*/ 1)), Ok(CallbackAdmission::Rejected(error)) if error == \"code-mode host exceeded its pending delegate callback limit\" )");
        (Assert_eq, "state.require_open(), Ok(())");
        (Assert, "state.finish_notification(\"execution\").is_none()");
        (Assert, "matches!( state.admit_invocation(&tool_call(\"execution\", /*invocation_id*/ 2)), Ok(CallbackAdmission::Active(..)) )") ] }
  let terminated_cells_cancel_pending_notifications () : scenario =
    { name = "terminated_cells_cancel_pending_notifications";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "admit_notification";
        "notification";
        "cancel_notifications";
        "to_string";
        "is_cancelled";
        "finish_notification";
        "is_none" ];
      steps = [ (Expect, "register execution");
        (Expect, "admit notification");
        (Panic, "\"notification was not admitted\"");
        (Assert, "cancellation.is_cancelled()");
        (Assert, "state.finish_notification(\"execution\").is_none()") ] }
  let disconnect_revokes_callbacks_and_returns_each_live_cell_once () : scenario =
    { name = "disconnect_revokes_callbacks_and_returns_each_live_cell_once";
      source = "code-mode/src/grpc_session/state_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "begin_execution";
        "request";
        "new";
        "expect";
        "admit_execution";
        "admit_invocation";
        "tool_call";
        "admit_notification";
        "notification";
        "close";
        "to_string";
        "into_iter";
        "map";
        "is_cancelled";
        "is_empty";
        "require_open" ];
      steps = [ (Expect, "register execution");
        (Expect, "admit execution");
        (Expect, "accept invocation");
        (Panic, "\"invocation was not admitted\"");
        (Expect, "admit notification");
        (Panic, "\"notification was not admitted\"");
        (Assert_eq, "state .close(Some(\"lease closed\".to_string())) .into_iter() .map(|(cell_id, _)| cell_id) .collect::<Vec<_>>(), vec![CellId::new(\"cell\".to_string())]");
        (Assert, "cancellation.is_cancelled()");
        (Assert, "notification_cancellation.is_cancelled()");
        (Assert, "state.close(/*failure*/ None).is_empty()");
        (Assert_eq, "state.require_open(), Err(\"lease closed\".to_string())") ] }
end
module CodeModeSrcToolCatalogTests = struct
  let references_require_an_acknowledged_matching_admission () : scenario =
    { name = "references_require_an_acknowledged_matching_admission";
      source = "code-mode/src/tool_catalog_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new";
        "default";
        "from";
        "to_string";
        "namespaced";
        "prepare";
        "unwrap";
        "reuses_catalog";
        "is_none";
        "revision";
        "drop";
        "accepted";
        "try_lock";
        "ptr_eq";
        "as_ref";
        "insert" ];
      steps = [ (Assert, "!cancelled.reuses_catalog()");
        (Assert, "CatalogAdmission::prepare(&cache, &tools, &instructions).is_none()");
        (Assert, "!registration.reuses_catalog()");
        (Assert, "registration.revision() > abandoned_revision");
        (Assert, "hit.reuses_catalog()");
        (Assert_eq, "hit.revision(), revision");
        (Assert, "!registration.reuses_catalog()");
        (Assert, "Arc::ptr_eq( &first.tools.as_ref().unwrap()[0], &second.tools.as_ref().unwrap()[0], )");
        (Assert, "!refresh.reuses_catalog()");
        (Assert, "!CatalogAdmission::prepare(&cache, &tools, &instructions) .unwrap() .reuses_catalog()") ] }
end
let all_scenarios : scenario list =
  [ CodeModeSrcGrpcSessionCallbacksTests.missing_invocation_completion_racing_cancellation_preserves_session ();
    CodeModeSrcGrpcSessionCallbacksTests.tool_call_heartbeats_do_not_enter_callback_admission ();
    CodeModeSrcGrpcSessionCallbacksTests.cancelled_completion_does_not_wait_for_delivery_capacity ();
    CodeModeSrcGrpcSessionCallbacksTests.shutdown_is_ordered_with_session_failure ();
    CodeModeSrcGrpcSessionCompletionTests.completion_size_includes_the_protobuf_envelope ();
    CodeModeSrcGrpcSessionCompletionTests.delegate_errors_larger_than_64_kib_are_preserved ();
    CodeModeSrcGrpcSessionCompletionTests.completion_at_exact_message_limit_is_accepted ();
    CodeModeSrcGrpcSessionConversionTests.execute_request_preserves_tool_schemas_namespaces_and_limits ();
    CodeModeSrcGrpcSessionConversionTests.older_hosts_receive_inline_guidance_in_both_catalog_formats ();
    CodeModeSrcGrpcSessionConversionTests.tool_call_decodes_structured_input_and_namespace ();
    CodeModeSrcGrpcSessionConversionTests.runtime_response_decodes_mixed_content_items ();
    CodeModeSrcGrpcSessionConversionTests.wait_outcome_preserves_missing_cell_state ();
    CodeModeSrcGrpcSessionConversionTests.oversized_response_cell_ids_are_rejected ();
    CodeModeSrcGrpcSessionConversionTests.invalid_output_enums_and_missing_oneofs_are_rejected ();
    CodeModeSrcGrpcSessionConversionTests.host_timing_preserves_zero_and_nanosecond_precision ();
    CodeModeSrcGrpcSessionConversionTests.completed_wait_reads_optional_buffered_duration_from_response_metadata ();
    CodeModeSrcGrpcSessionDeadlineTests.stalled_transport_fails_after_its_deadline ();
    CodeModeSrcGrpcSessionDeadlineTests.requested_runtime_duration_is_added_to_the_transport_deadline ();
    CodeModeSrcGrpcSessionDeadlineTests.default_execution_yield_and_grace_extend_the_outcome_deadline ();
    CodeModeSrcGrpcSessionDeadlineTests.transport_status_is_preserved ();
    CodeModeSrcGrpcSessionDeadlineTests.transport_status_messages_are_bounded_at_utf8_boundaries ();
    CodeModeSrcGrpcSessionDeadlineTests.stalled_channel_acquisition_times_out_and_remains_retryable ();
    CodeModeSrcGrpcSessionGenerationTests.first_generation_preserves_existing_cell_ids ();
    CodeModeSrcGrpcSessionGenerationTests.first_generation_preserves_opaque_cell_ids_that_resemble_generation_prefixes ();
    CodeModeSrcGrpcSessionGenerationTests.later_generations_prefix_public_ids_and_strip_wire_ids ();
    CodeModeSrcGrpcSessionGenerationTests.stale_generation_ids_are_rejected_after_reconnection ();
    CodeModeSrcGrpcSessionGenerationTests.reconnect_maps_every_delegate_callback_to_its_generation ();
    CodeModeSrcGrpcSessionGenerationTests.reconnected_execution_maps_started_and_initial_response_ids ();
    CodeModeSrcGrpcSessionGenerationTests.reconnected_wait_maps_live_and_missing_outcomes ();
    CodeModeSrcGrpcSessionGenerationTests.cell_id_remapping_preserves_code_mode_host_duration ();
    CodeModeSrcGrpcSessionStateTests.callbacks_use_their_execution_delegate_before_cell_admission ();
    CodeModeSrcGrpcSessionStateTests.cell_closure_drains_notifications_and_cancels_tool_callbacks ();
    CodeModeSrcGrpcSessionStateTests.cell_closure_waits_until_the_started_cell_is_claimed ();
    CodeModeSrcGrpcSessionStateTests.oversized_cell_ids_are_rejected_before_admission ();
    CodeModeSrcGrpcSessionStateTests.callbacks_cannot_claim_another_executions_cell ();
    CodeModeSrcGrpcSessionStateTests.abandonment_before_start_ignores_later_cell_closure ();
    CodeModeSrcGrpcSessionStateTests.abandonment_revokes_callbacks_and_ignores_late_events ();
    CodeModeSrcGrpcSessionStateTests.invocation_cancellation_revokes_delegate_and_late_completion ();
    CodeModeSrcGrpcSessionStateTests.duplicate_invocation_ids_are_rejected ();
    CodeModeSrcGrpcSessionStateTests.tool_callbacks_must_match_the_executions_enabled_tools ();
    CodeModeSrcGrpcSessionStateTests.execution_call_ids_must_be_bounded ();
    CodeModeSrcGrpcSessionStateTests.notification_call_ids_must_match_their_execution ();
    CodeModeSrcGrpcSessionStateTests.malformed_callback_ids_are_rejected_before_retention ();
    CodeModeSrcGrpcSessionStateTests.notifications_and_tools_share_the_pending_delegate_limit ();
    CodeModeSrcGrpcSessionStateTests.terminated_cells_cancel_pending_notifications ();
    CodeModeSrcGrpcSessionStateTests.disconnect_revokes_callbacks_and_returns_each_live_cell_once ();
    CodeModeSrcToolCatalogTests.references_require_an_acknowledged_matching_admission () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
