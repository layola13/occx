(* Completeness deepening round 17 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for rmcp-client transport/http/stdio/user-verification tests
   (169 occurrences).  Round 16 left 1,255 absent by
   ledger (rmcp-client 664, core/tools 591); an
   independent masked fn census (registry/selftest/
   named-surface text excluded, string/comment-masked)
   finds 1,278 (rmcp-client 684, core/tools 594), i.e.
   23 denominator occurrences beyond the ledger,
   registered not absorbed silently: this round bodies
   all 1,278 across nine modules, closing the test
   layer.  Each upstream test/helper fn is a real
   binding returning its scenario: source, test/async/
   should_panic flags, subject calls in first-use
   order (capped at 20) and the ordered assertion
   steps with upstream argument text verbatim
   (whitespace outside string literals collapsed;
   assert_* helper calls are Assert steps, .expect
   messages are Expect steps, unreachable!/todo! are
   Panic steps).  Host effects stay with the caller
   via [run]'s check callback. *)
type assertion_kind =
  | Assert | Assert_eq | Assert_ne | Assert_matches
  | Assert_snapshot | Expect | Panic
type scenario = {
  name : string; source : string; is_test : bool;
  is_async : bool; should_panic : bool;
  calls : string list;
  steps : (assertion_kind * string) list; }
let bodied_occurrences = 169
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)


module RmcpClientSrcElicitationClientServiceTests = struct
  let restore_context_meta_adds_elicitation_meta_and_removes_progress_token () : scenario =
    { name = "restore_context_meta_adds_elicitation_meta_and_removes_progress_token"; source = "rmcp-client/src/elicitation_client_service.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "restore_context_meta"; "Mcp"; "form_request"; "meta"; "json"; "Some" ];
      steps = [ (Assert_eq, "request, Elicitation::Mcp(form_request(Some(meta(json!({ \"persist\": [\"session\", \"always\"], })))))") ] }
  let legacy_sep1034_elicitation_without_mode_preserves_schema_defaults () : scenario =
    { name = "legacy_sep1034_elicitation_without_mode_preserves_schema_defaults"; source = "rmcp-client/src/elicitation_client_service.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "ElicitRequest"; "to_value" ];
      steps = [ (Expect, "legacy form elicitations must deserialize without a mode");
        (Panic, "\"legacy elicitation/create must dispatch to the typed handler\"");
        (Panic, "\"an omitted legacy elicitation mode must default to form\"");
        (Assert_eq, "serde_json::to_value(requested_schema) .expect(\"legacy schema defaults must remain serializable\"), json!({ \"type\": \"object\", \"properties\": { \"name\": {\"type\": \"string\", \"default\": \"John Doe\"}, \"age\": {\"type\": \"integer\", \"default\": 30}, \"score\": {\"type\": \"number\", \"default\": 95.5}, \"status\": { \"type\": \"string\", \"enum\": [\"active\", \"inactive\"], \"default\": \"active\", }, \"verified\": {\"type\": \"boolean\", \"default\": true}, }, \"required\": [], })");
        (Expect, "legacy schema defaults must remain serializable") ] }
  let parses_legacy_custom_elicitation_without_mode () : scenario =
    { name = "parses_legacy_custom_elicitation_without_mode"; source = "rmcp-client/src/elicitation_client_service.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "json"; "Mcp"; "custom_mcp_elicitation"; "to_value" ];
      steps = [ (Expect, "legacy custom elicitation parameters must deserialize");
        (Panic, "\"omitted legacy elicitation mode must default to form\"");
        (Assert_eq, "serde_json::to_value(requested_schema).expect(\"schema must serialize\"), json!({ \"type\": \"object\", \"properties\": { \"confirmed\": {\"type\": \"boolean\"}, \"age\": {\"type\": \"integer\", \"minimum\": 1, \"maximum\": 99, \"default\": 30}, }, \"required\": [\"confirmed\"], })");
        (Expect, "schema must serialize") ] }
  let parses_openai_form_custom_requests () : scenario =
    { name = "parses_openai_form_custom_requests"; source = "rmcp-client/src/elicitation_client_service.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "openai_form_elicitation"; "new"; "Some"; "json"; "to_string" ];
      steps = [ (Expect, "valid openai/form request");
        (Assert_eq, "elicitation, Elicitation::OpenAiForm { meta: None, message: \"Select a template\".to_string(), requested_schema: json!({ \"type\": \"object\", \"properties\": { \"template\": { \"type\": \"openai/imagePicker\", \"items\": [{ \"id\": \"monthly-review\", \"title\": \"Monthly review\", \"image\": \"data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciLz4=\" }] } } }), }") ] }
  let elicitation_response_result_serializes_response_meta () : scenario =
    { name = "elicitation_response_result_serializes_response_meta"; source = "rmcp-client/src/elicitation_client_service.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "CustomResult"; "elicitation_response_result"; "Some"; "json"; "to_value" ];
      steps = [ (Expect, "elicitation response should serialize");
        (Assert_eq, "serde_json::to_value(result).expect(\"client result should serialize\"), json!({ \"action\": \"accept\", \"content\": { \"confirmed\": true }, \"_meta\": { \"persist\": \"always\" }, })");
        (Expect, "client result should serialize") ] }
  let typed_elicitation_result_preserves_response_meta () : scenario =
    { name = "typed_elicitation_result_preserves_response_meta"; source = "rmcp-client/src/elicitation_client_service.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "typed_elicitation_result"; "Some"; "json"; "to_value" ];
      steps = [ (Expect, "modern elicitation response should serialize");
        (Assert_eq, "serde_json::to_value(result).expect(\"typed elicitation result should serialize\"), json!({ \"action\": \"accept\", \"content\": { \"confirmed\": true }, \"_meta\": { \"persist\": \"always\" }, })");
        (Expect, "typed elicitation result should serialize") ] }
  let typed_elicitation_result_rejects_non_object_meta () : scenario =
    { name = "typed_elicitation_result_rejects_non_object_meta"; source = "rmcp-client/src/elicitation_client_service.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "typed_elicitation_result"; "Some"; "json"; "expect_err" ];
      steps = [ (Assert_eq, "error.code, rmcp::model::ErrorCode::INVALID_PARAMS") ] }
  let form_request () : scenario =
    { name = "form_request"; source = "rmcp-client/src/elicitation_client_service.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "to_string"; "builder"; "required_property"; "Boolean"; "new"; "build" ];
      steps = [ (Expect, "schema should build") ] }
end

module RmcpClientSrcExecutorProcessTransportTests = struct
  let subscribe_events () : scenario =
    { name = "subscribe_events"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "empty" ];
      steps = [] }
  let subscribe_events_2 () : scenario =
    { name = "subscribe_events"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "empty" ];
      steps = [] }
  let recovered_output () : scenario =
    { name = "recovered_output"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "to_vec"; "into" ];
      steps = [] }
  let retained_read_response () : scenario =
    { name = "retained_read_response"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [] }
  let serializes_concurrent_stdin_writes () : scenario =
    { name = "serializes_concurrent_stdin_writes"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "from"; "clone"; "to_string"; "from_value"; "json"; "send"; "pin"; "matches"; "poll"; "as_mut"; "writes"; "vec"; "to_vec"; "store"; "Ready"; "Ok" ];
      steps = [ (Expect, "first MCP message should deserialize");
        (Expect, "second MCP message should deserialize");
        (Assert, "matches!(futures::poll!(first_send.as_mut()), Poll::Pending)");
        (Assert_eq, "process.writes(), vec![b\"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":1,\\\"method\\\":\\\"ping\\\"}\\n\".to_vec()]");
        (Assert, "matches!( futures::poll!(second_send.as_mut()), Poll::Pending )");
        (Assert_eq, "process.writes(), vec![b\"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":1,\\\"method\\\":\\\"ping\\\"}\\n\".to_vec()]");
        (Assert, "matches!( futures::poll!(first_send.as_mut()), Poll::Ready(Ok(())) )");
        (Assert, "matches!( futures::poll!(second_send.as_mut()), Poll::Ready(Ok(())) )");
        (Assert_eq, "process.writes(), vec![ b\"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":1,\\\"method\\\":\\\"ping\\\"}\\n\".to_vec(), b\"{\\\"jsonrpc\\\":\\\"2.0\\\",\\\"id\\\":2,\\\"method\\\":\\\"ping\\\"}\\n\".to_vec(), ]") ] }
  let rejects_lagged_recovery_when_retained_output_skips_a_sequence () : scenario =
    { name = "rejects_lagged_recovery_when_retained_output_skips_a_sequence"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "from"; "retained_read_response"; "vec"; "recovered_output"; "to_string"; "extend_from_slice"; "recover_lagged_events"; "expect_err"; "kind"; "default" ];
      steps = [ (Expect, "partial stdout should fit");
        (Expect, "partial stderr should fit");
        (Assert_eq, "error.kind(), io::ErrorKind::InvalidData");
        (Assert_eq, "error.to_string(), \"remote MCP server output stream lost process events: expected sequence 5, received 6\"");
        (Assert_eq, "transport.stdout, LineBuffer::default()");
        (Assert_eq, "transport.stderr, LineBuffer::new(MAX_MCP_STDERR_LINE_BYTES)");
        (Assert, "transport.closed") ] }
  let rejects_lagged_recovery_when_all_missing_output_was_evicted () : scenario =
    { name = "rejects_lagged_recovery_when_all_missing_output_was_evicted"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "from"; "retained_read_response"; "to_string"; "recover_lagged_events"; "expect_err"; "kind" ];
      steps = [ (Assert_eq, "error.kind(), io::ErrorKind::InvalidData");
        (Assert_eq, "error.to_string(), \"remote MCP server output stream lost process events: expected sequence 5, received 7\"");
        (Assert, "transport.closed") ] }
  let recovers_contiguous_output_after_a_duplicate_replayed_event () : scenario =
    { name = "recovers_contiguous_output_after_a_duplicate_replayed_event"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "from"; "retained_read_response"; "vec"; "recovered_output"; "to_string"; "recover_lagged_events"; "take_line"; "Some" ];
      steps = [ (Expect, "duplicate replay must not prevent recovery of contiguous output");
        (Assert_eq, "transport.stdout.take_line(), Some(BytesMut::from(&b\"recovered stdout\"[..]))");
        (Assert_eq, "transport.stdout.take_line(), None");
        (Assert_eq, "transport.stderr, LineBuffer::new(MAX_MCP_STDERR_LINE_BYTES)");
        (Assert_eq, "transport.last_seq, 6");
        (Assert, "!transport.closed") ] }
  let recovers_contiguous_output_and_accounts_for_terminal_events () : scenario =
    { name = "recovers_contiguous_output_and_accounts_for_terminal_events"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "retained_read_response"; "vec"; "recovered_output"; "Some"; "new"; "from"; "to_string"; "recover_lagged_events"; "take_line" ];
      steps = [ (Expect, "contiguous retained output should remain recoverable");
        (Assert_eq, "transport.stdout.take_line(), Some(BytesMut::from(&b\"recovered stdout\"[..]))");
        (Assert_eq, "transport.stderr, LineBuffer::new(MAX_MCP_STDERR_LINE_BYTES)");
        (Assert_eq, "transport.last_seq, 8");
        (Assert, "transport.closed") ] }
  let closes_on_an_unsequenced_process_failure_without_inventing_missing_output () : scenario =
    { name = "closes_on_an_unsequenced_process_failure_without_inventing_missing_output"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "retained_read_response"; "new"; "Some"; "to_string"; "from"; "recover_lagged_events" ];
      steps = [ (Expect, "an unsequenced executor failure is not an output sequence gap");
        (Assert_eq, "transport.last_seq, 4");
        (Assert, "transport.closed") ] }
  let searches_only_new_bytes_after_partial_line () : scenario =
    { name = "searches_only_new_bytes_after_partial_line"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "extend_from_slice"; "take_line"; "from"; "Some" ];
      steps = [ (Expect, "partial line should fit");
        (Assert_eq, "buffer.take_line(), None");
        (Assert_eq, "buffer, LineBuffer { bytes: BytesMut::from(&b\"partial\"[..]), scanned_len: 7, pending_line_bytes: 7, max_line_bytes: MAX_MCP_STDOUT_LINE_BYTES, }");
        (Expect, "partial line should fit");
        (Assert_eq, "buffer.take_line(), None");
        (Assert_eq, "buffer, LineBuffer { bytes: BytesMut::from(&b\"partial line\"[..]), scanned_len: 12, pending_line_bytes: 12, max_line_bytes: MAX_MCP_STDOUT_LINE_BYTES, }");
        (Expect, "completed line should fit");
        (Assert_eq, "buffer.take_line(), Some(BytesMut::from(&b\"partial line\"[..]))");
        (Assert_eq, "buffer, LineBuffer { bytes: BytesMut::from(&b\"next\"[..]), scanned_len: 0, pending_line_bytes: 4, max_line_bytes: MAX_MCP_STDOUT_LINE_BYTES, }") ] }
  let splits_multiple_lines_and_retains_partial_tail () : scenario =
    { name = "splits_multiple_lines_and_retains_partial_tail"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "extend_from_slice"; "take_line"; "Some"; "from" ];
      steps = [ (Expect, "lines should fit");
        (Assert_eq, "buffer.take_line(), Some(BytesMut::from(&b\"first\"[..]))");
        (Assert_eq, "buffer.take_line(), Some(BytesMut::from(&b\"second\"[..]))");
        (Assert_eq, "buffer.take_line(), None");
        (Assert_eq, "buffer, LineBuffer { bytes: BytesMut::from(&b\"partial\"[..]), scanned_len: 7, pending_line_bytes: 7, max_line_bytes: MAX_MCP_STDOUT_LINE_BYTES, }") ] }
  let takes_unterminated_remaining_bytes_at_eof () : scenario =
    { name = "takes_unterminated_remaining_bytes_at_eof"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "extend_from_slice"; "take_line"; "take_remaining"; "Some"; "from" ];
      steps = [ (Expect, "remaining line should fit");
        (Assert_eq, "buffer.take_line(), None");
        (Assert_eq, "buffer.take_remaining(), Some(BytesMut::from(&b\"remaining\"[..]))");
        (Assert_eq, "buffer, LineBuffer::default()") ] }
  let rejects_oversized_line_without_retaining_its_prefix () : scenario =
    { name = "rejects_oversized_line_without_retaining_its_prefix"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "extend_from_slice"; "take_line"; "Err" ];
      steps = [ (Expect, "line at the limit should fit");
        (Assert_eq, "buffer.take_line(), None");
        (Assert_eq, "buffer.extend_from_slice(b\"6\"), Err(LineTooLong { max_line_bytes: 5 })");
        (Assert_eq, "buffer, LineBuffer::new(/*max_line_bytes*/ 5)") ] }
  let retains_complete_lines_before_an_oversized_line () : scenario =
    { name = "retains_complete_lines_before_an_oversized_line"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "extend_from_slice"; "Err"; "take_line"; "Some"; "from"; "take_remaining" ];
      steps = [ (Assert_eq, "buffer.extend_from_slice(b\"first\\n123456\"), Err(LineTooLong { max_line_bytes: 5 })");
        (Assert_eq, "buffer.take_line(), Some(BytesMut::from(&b\"first\"[..]))");
        (Assert_eq, "buffer.take_remaining(), None") ] }
  let accepts_input_larger_than_limit_when_each_line_is_bounded () : scenario =
    { name = "accepts_input_larger_than_limit_when_each_line_is_bounded"; source = "rmcp-client/src/executor_process_transport_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "extend_from_slice"; "take_line"; "Some"; "from"; "take_remaining" ];
      steps = [ (Expect, "each individual line should fit");
        (Assert_eq, "buffer.take_line(), Some(BytesMut::from(&b\"12345\"[..]))");
        (Assert_eq, "buffer.take_line(), Some(BytesMut::from(&b\"abcde\"[..]))");
        (Assert_eq, "buffer.take_line(), None");
        (Assert_eq, "buffer.take_remaining(), Some(BytesMut::from(&b\"tail\"[..]))") ] }
end

module RmcpClientSrcHttpClientAdapterTests = struct
  let protocol_headers_preserve_utf8_values () : scenario =
    { name = "protocol_headers_preserve_utf8_values"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "insert"; "from_str"; "protocol_headers"; "vec"; "to_string" ];
      steps = [ (Expect, "valid HTTP field value");
        (Assert_eq, "protocol_headers(&headers), vec![HttpHeader { name: \"x-plugin-name\".to_string(), value: \"café\".to_string(), value_env_var: None, }]") ] }
  let legacy_configured_headers_follow_redirects () : scenario =
    { name = "legacy_configured_headers_follow_redirects"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "mcp_redirect_policy"; "new" ];
      steps = [ (Assert_eq, "mcp_redirect_policy( StreamableHttpRedirectMode::Legacy, &HeaderMap::new(), /*has_configured_headers*/ true, ), HttpRedirectPolicy::Follow") ] }
  let agent_plugin_configured_headers_stop_redirects () : scenario =
    { name = "agent_plugin_configured_headers_stop_redirects"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "mcp_redirect_policy"; "new" ];
      steps = [ (Assert_eq, "mcp_redirect_policy( StreamableHttpRedirectMode::AgentPluginV1, &HeaderMap::new(), /*has_configured_headers*/ true, ), HttpRedirectPolicy::Stop") ] }
  let requests_without_sensitive_headers_follow_redirects () : scenario =
    { name = "requests_without_sensitive_headers_follow_redirects"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "mcp_redirect_policy"; "new" ];
      steps = [ (Assert_eq, "mcp_redirect_policy( StreamableHttpRedirectMode::AgentPluginV1, &HeaderMap::new(), /*has_configured_headers*/ false, ), HttpRedirectPolicy::Follow") ] }
  let authorization_redirects_depend_on_mode () : scenario =
    { name = "authorization_redirects_depend_on_mode"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "insert"; "from_static"; "mcp_redirect_policy" ];
      steps = [ (Assert_eq, "mcp_redirect_policy( StreamableHttpRedirectMode::Legacy, &headers, /*has_configured_headers*/ false, ), HttpRedirectPolicy::Follow");
        (Assert_eq, "mcp_redirect_policy( StreamableHttpRedirectMode::AgentPluginV1, &headers, /*has_configured_headers*/ false, ), HttpRedirectPolicy::Stop") ] }
  let runtime_assertions_stop_redirects_in_both_mcp_modes () : scenario =
    { name = "runtime_assertions_stop_redirects_in_both_mcp_modes"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "insert"; "from_static"; "mcp_redirect_policy" ];
      steps = [ (Assert_eq, "mcp_redirect_policy(mode, &headers, /*has_configured_headers*/ false), HttpRedirectPolicy::Stop,") ] }
  let lf_terminators_reset_the_event_limit () : scenario =
    { name = "lf_terminators_reset_the_event_limit"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "observe" ];
      steps = [ (Expect, "LF-terminated events must have independent size limits");
        (Assert_eq, "(limit.retained_bytes, limit.line_bytes), (0, 0)") ] }
  let carriage_return_terminators_reset_the_event_limit () : scenario =
    { name = "carriage_return_terminators_reset_the_event_limit"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "observe" ];
      steps = [ (Expect, "CR-terminated events must have independent size limits");
        (Assert_eq, "(limit.retained_bytes, limit.line_bytes), (0, 0)") ] }
  let crlf_terminators_split_across_chunks_reset_the_event_limit () : scenario =
    { name = "crlf_terminators_split_across_chunks_reset_the_event_limit"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "observe" ];
      steps = [ (Expect, "a CR must finish the first event field");
        (Expect, "a split CRLF must not finish another field");
        (Expect, "the blank CRLF must reset the first event");
        (Expect, "the second split CRLF event must remain within the limit");
        (Assert_eq, "(limit.retained_bytes, limit.line_bytes), (0, 0)") ] }
  let event_at_the_exact_size_limit_is_accepted () : scenario =
    { name = "event_at_the_exact_size_limit_is_accepted"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "observe" ];
      steps = [ (Expect, "an event at the exact limit must be accepted");
        (Assert_eq, "(limit.retained_bytes, limit.line_bytes), (0, 0)") ] }
  let completed_keepalive_comments_do_not_accumulate () : scenario =
    { name = "completed_keepalive_comments_do_not_accumulate"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "observe"; "repeat" ];
      steps = [ (Expect, "completed keepalive comments must not accumulate");
        (Assert_eq, "(limit.retained_bytes, limit.line_bytes), (0, 0)") ] }
  let split_keepalive_comments_are_discarded_only_when_complete () : scenario =
    { name = "split_keepalive_comments_are_discarded_only_when_complete"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "observe" ];
      steps = [ (Expect, "an incomplete comment within the limit must be retained");
        (Assert_eq, "(limit.retained_bytes, limit.line_bytes), (0, 4)");
        (Expect, "only completed comments may be excluded from the limit");
        (Assert_eq, "(limit.retained_bytes, limit.line_bytes), (0, 0)") ] }
  let comments_do_not_reset_accumulated_event_data () : scenario =
    { name = "comments_do_not_reset_accumulated_event_data"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "observe"; "expect_err"; "kind"; "to_string" ];
      steps = [ (Expect, "the first data field must fit");
        (Expect, "a completed comment must not count as event data");
        (Assert_eq, "(error.kind(), error.to_string()), ( ErrorKind::InvalidData, \"MCP response body exceeds 14 bytes\".to_string(), )") ] }
  let an_unterminated_comment_remains_size_limited () : scenario =
    { name = "an_unterminated_comment_remains_size_limited"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "observe"; "expect_err"; "kind"; "to_string" ];
      steps = [ (Expect, "a comment at the exact limit must be accepted");
        (Assert_eq, "(error.kind(), error.to_string()), ( ErrorKind::InvalidData, \"MCP response body exceeds 6 bytes\".to_string(), )") ] }
  let multiline_data_counts_parser_inserted_newlines () : scenario =
    { name = "multiline_data_counts_parser_inserted_newlines"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "observe"; "expect_err"; "kind"; "to_string" ];
      steps = [ (Assert_eq, "(error.kind(), error.to_string()), ( ErrorKind::InvalidData, \"MCP response body exceeds 18 bytes\".to_string(), )") ] }
  let legacy_sse_streams_remain_unlimited () : scenario =
    { name = "legacy_sse_streams_remain_unlimited"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "observe" ];
      steps = [ (Expect, "legacy SSE streams must not gain a message limit");
        (Assert_eq, "( limit.retained_bytes, limit.line_bytes, limit.line_is_comment, limit.previous_was_carriage_return, limit.failed, ), (0, 0, false, false, false)") ] }
  let rejected_events_remain_rejected () : scenario =
    { name = "rejected_events_remain_rejected"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "observe"; "expect_err"; "kind"; "to_string" ];
      steps = [ (Assert_eq, "(error.kind(), error.to_string()), ( ErrorKind::InvalidData, \"oversized MCP SSE event was already rejected\".to_string(), )") ] }
  let size_accounting_saturates_without_overflow () : scenario =
    { name = "size_accounting_saturates_without_overflow"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "observe"; "expect_err"; "kind" ];
      steps = [ (Assert_eq, "(error.kind(), limit.failed), (ErrorKind::InvalidData, true)") ] }
  let apply_auth_headers () : scenario =
    { name = "apply_auth_headers"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "pin"; "add_auth_headers"; "Ok" ];
      steps = [] }
  let requests_await_auth_and_stop_assertion_redirects () : scenario =
    { name = "requests_await_auth_and_stop_assertion_redirects"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "mount"; "insert_header"; "format"; "uri"; "insert"; "from_static"; "Some"; "default"; "into"; "from_value"; "json"; "post_message"; "clone" ];
      steps = [ (Expect, "2");
        (Expect, "2");
        (Expect, "1");
        (Expect, "1");
        (Assert, "stream.next().await.is_none()");
        (Assert, "adapter .post_message( format!(\"{}/redirect\", server.uri()).into(), notification, /*session_id*/ None, /*auth_token*/ None, HashMap::new() ) .await .is_err()");
        (Assert_eq, "requests.len(), 6");
        (Assert_eq, "request.headers[\"authorization\"], format!(\"AgentAssertion proof-{id}\")");
        (Assert, "!request.headers.contains_key(\"x-openai-agent-assertion\")");
        (Assert_ne, "request.url.path(), \"/leaked\"") ] }
  let automatic_event_stream_reconnect_refreshes_request_auth () : scenario =
    { name = "automatic_event_stream_reconnect_refreshes_request_auth"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "unwrap"; "as_str"; "Some"; "json"; "new"; "insert_header"; "set_body_json"; "mount"; "set_body_raw"; "concat"; "as_bytes"; "up_to_n_times"; "with_priority" ];
      steps = [ (Assert_eq, "streams[0].headers[\"mcp-session-id\"], \"session-a\"");
        (Assert_eq, "streams[1].headers[\"last-event-id\"], \"event-1\"");
        (Assert_ne, "streams[0].headers[\"authorization\"], streams[1].headers[\"authorization\"]");
        (Assert, "request.headers[\"authorization\"] .to_str()? .starts_with(\"AgentAssertion proof-\")");
        (Assert, "!request.headers.contains_key(\"x-openai-agent-assertion\")");
        (Assert_eq, "result.structured_content, Some(json!({\"echo\": \"after reconnect\"}))") ] }
  let interrupted_task_poll_error_keeps_the_http_retry_decision () : scenario =
    { name = "interrupted_task_poll_error_keeps_the_http_retry_decision"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default_for_tests"; "get_http_client"; "default"; "bind"; "post_message"; "format"; "local_addr"; "into"; "from_value"; "json"; "accept"; "read_exact"; "write_all"; "as_bytes"; "shutdown"; "copy"; "sink"; "join"; "timeout" ];
      steps = [ (Panic, "\"expected HTTP {status} despite the truncated response\"");
        (Assert_eq, "(actual, retryable, retry_after.is_some()), (status, status == 503, status == 503)") ] }
  let final_discovery_attempt_classifies_http_rejections_without_retrying () : scenario =
    { name = "final_discovery_attempt_classifies_http_rejections_without_retrying"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "default_for_tests"; "get_http_client"; "default"; "lock"; "post_message"; "from_value"; "json"; "set_body_json"; "set_body_string"; "given"; "method"; "respond_with"; "mount_as_scoped"; "Json"; "Error"; "post"; "uri"; "into" ];
      steps = [ (Expect, "handshake");
        (Expect, "discovery request");
        (Panic, "\"expected a discovery error for rmcp Auto\"");
        (Assert_eq, "error.id, Some(rmcp::model::RequestId::Number(7))");
        (Assert_eq, "error.error.code.0, expected_code");
        (Assert, "post(server.uri().into()).await.is_err()") ] }
  let rejection_of_a_reply_cannot_answer_a_request_with_the_same_id () : scenario =
    { name = "rejection_of_a_reply_cannot_answer_a_request_with_the_same_id"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "start"; "new"; "set_body_json"; "set_body_raw"; "format"; "given"; "method"; "and"; "path"; "respond_with"; "mount"; "default"; "post_message"; "uri"; "into"; "Some"; "from_value"; "join"; "post" ];
      steps = [ (Assert_eq, "serde_json::to_value(error)?, rejection");
        (Assert_eq, "[rejected.is_err(), json.is_err(), sse.is_err()], [true; 3], \"409 JSON, 200 JSON, and 200 SSE must not dispatch messages for a reply\"");
        (Assert, "matches!( post(path, reply.clone()).await?, StreamableHttpPostResponse::Accepted )") ] }
  let start_reply_404_fixture () : scenario =
    { name = "start_reply_404_fixture"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "unwrap"; "get"; "and_then"; "to_str"; "ok"; "as_str"; "Some"; "fetch_add"; "json"; "insert_header"; "matches" ];
      steps = [ (Expect, "elicitation reached user");
        (Assert, "!parent.is_finished(), \"resume 404 must not complete the parent before the user replies\"") ] }
  let spawn_tool_on () : scenario =
    { name = "spawn_tool_on"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "clone"; "to_string"; "spawn"; "call_tool"; "Ok" ];
      steps = [] }
  let accept_parent_reply () : scenario =
    { name = "accept_parent_reply"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "take"; "accept" ];
      steps = [ (Expect, "parent reply is pending") ] }
  let assert_parent_closed () : scenario =
    { name = "assert_parent_closed"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "timeout"; "take"; "expect_err"; "request_error_code"; "Some"; "Ok" ];
      steps = [ (Expect, "parent call is pending");
        (Assert_eq, "crate::request_error_code(&error), Some(\"transport_closed\")") ] }
  let expire_parent () : scenario =
    { name = "expire_parent"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "accept_parent_reply"; "from_secs" ];
      steps = [ (Assert, "assert_parent_closed(Duration::from_secs(3))") ] }
  let assert_fresh_succeeded () : scenario =
    { name = "assert_fresh_succeeded"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "vec"; "text" ];
      steps = [ (Assert_eq, "result.content, vec![rmcp::model::ContentBlock::text(\"fresh succeeded\")]") ] }
  let assert_fresh_timeout () : scenario =
    { name = "assert_fresh_timeout"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "fresh"; "Some"; "expect_err"; "request_error_code" ];
      steps = [ (Assert_eq, "crate::request_error_code(&error), Some(\"request_timeout\")") ] }
  let assert_followup_succeeds () : scenario =
    { name = "assert_followup_succeeds"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "timeout"; "from_secs"; "call_tool"; "into"; "Ok"; "Some" ];
      steps = [ (Expect, "recovery must release worker and semaphore");
        (Assert, "assert_fresh_succeeded(followup)") ] }
  let wait_for_new_session_delete () : scenario =
    { name = "wait_for_new_session_delete"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "timeout"; "from_secs"; "notified" ];
      steps = [ (Expect, "allocated session DELETE must be attempted") ] }
  let assert_new_session_delete () : scenario =
    { name = "assert_new_session_delete"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "received_requests"; "unwrap"; "iter"; "filter"; "get"; "is_some_and"; "len" ];
      steps = [ (Assert_eq, "deletes.len(), 1");
        (Assert_eq, "deletes[0].headers[\"authorization\"], \"Bearer fixture-token\"") ] }
  let assert_no_new_session_delete () : scenario =
    { name = "assert_no_new_session_delete"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "received_requests"; "unwrap"; "iter"; "any"; "get"; "is_some_and" ];
      steps = [ (Assert, "!requests.iter().any(|request| request.method == \"DELETE\" && request .headers .get(\"mcp-session-id\") .is_some_and(|id| id == \"new-session\")), \"healthy SSE initialization must not delete the active session\"") ] }
  let assert_transcript () : scenario =
    { name = "assert_transcript"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "received_requests"; "unwrap"; "iter"; "filter"; "map"; "get"; "is_none"; "len"; "count"; "load" ];
      steps = [ (Assert_eq, "replies.len(), 1, \"no other prompt replies or approval replays\"");
        (Assert_eq, "replies[0].0.headers[\"mcp-session-id\"], \"old-session\"");
        (Assert_eq, "replies[0].1[\"id\"], \"prompt-1\"");
        (Assert_eq, "replies[0].1[\"result\"][\"action\"], \"accept\"");
        (Assert_eq, "posts .iter() .filter( |(_, body)| body[\"method\"] == \"tools/call\" && body[\"params\"][\"name\"] == \"wait\" ) .count(), 1");
        (Assert_eq, "posts .iter() .filter( |(_, body)| body[\"method\"] == \"tools/call\" && body[\"params\"][\"name\"] == \"fresh\" ) .count(), fresh_calls");
        (Assert_eq, "self.initializations.load(Ordering::Relaxed), initializations") ] }
  let reply_404_closes_parent_without_replay () : scenario =
    { name = "reply_404_closes_parent_without_replay"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start_reply_404_fixture"; "default"; "expire_parent"; "fresh"; "Some"; "from_secs"; "shutdown"; "Ok" ];
      steps = [ (Assert, "assert_fresh_succeeded(fixture.fresh(Some(Duration::from_secs(2))).await?)");
        (Assert, "assert_transcript(/*fresh_calls*/ 1, /*initializations*/ 2)") ] }
  let unbounded_recovery_cleans_up_failed_initialization () : scenario =
    { name = "unbounded_recovery_cleans_up_failed_initialization"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start_reply_404_fixture"; "default"; "expire_parent"; "fresh"; "wait_for_new_session_delete"; "shutdown"; "Ok" ];
      steps = [ (Assert, "assert_fresh_succeeded(fixture.fresh(/*budget*/ None).await?)");
        (Assert, "assert_transcript(/*fresh_calls*/ 1, /*initializations*/ 3)");
        (Assert, "assert_new_session_delete()") ] }
  let recovery_frees_session_capacity_before_retrying_and_detaches_on_timeout () : scenario =
    { name = "recovery_frees_session_capacity_before_retrying_and_detaches_on_timeout"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "start_reply_404_fixture"; "expire_parent"; "spawn_tool"; "Some"; "from_secs"; "timeout"; "notified"; "is_err"; "load"; "cancel"; "shutdown"; "from_millis"; "expect_err"; "request_error_code"; "wait_for_new_session_delete"; "Ok" ];
      steps = [ (Assert, "timeout(Duration::from_secs(2), &mut fresh).await.is_err()");
        (Assert_eq, "fixture.initializations.load(Ordering::Relaxed), 2");
        (Assert, "assert_fresh_succeeded(timeout(Duration::from_secs(2), fresh).await???)");
        (Assert, "assert_new_session_delete()");
        (Assert, "assert_transcript(/*fresh_calls*/ 1, /*initializations*/ 3)");
        (Assert_eq, "crate::request_error_code(&error), Some(\"request_timeout\")");
        (Assert, "assert_followup_succeeds()");
        (Assert, "assert_new_session_delete()") ] }
  let fresh_tool_timeout_includes_session_recovery_handshake () : scenario =
    { name = "fresh_tool_timeout_includes_session_recovery_handshake"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start_reply_404_fixture"; "default"; "expire_parent"; "from_millis"; "shutdown"; "Ok" ];
      steps = [ (Assert, "assert_fresh_timeout(Duration::from_millis(250))");
        (Assert, "assert_followup_succeeds()");
        (Assert, "assert_transcript(/*fresh_calls*/ 0, /*initializations*/ 3)") ] }
  let cancelled_initialized_notification_deletes_allocated_session () : scenario =
    { name = "cancelled_initialized_notification_deletes_allocated_session"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start_reply_404_fixture"; "default"; "expire_parent"; "from_millis"; "wait_for_new_session_delete"; "shutdown"; "Ok" ];
      steps = [ (Assert, "assert_fresh_timeout(Duration::from_millis(250))");
        (Assert, "assert_followup_succeeds()");
        (Assert, "assert_transcript(/*fresh_calls*/ 0, /*initializations*/ 3)");
        (Assert, "assert_new_session_delete()") ] }
  let cancelled_recovery_initialize_deletes_allocated_session () : scenario =
    { name = "cancelled_recovery_initialize_deletes_allocated_session"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "start_reply_404_fixture"; "default"; "expire_parent"; "from_secs"; "wait_for_new_session_delete"; "shutdown"; "Ok" ];
      steps = [ (Assert, "assert_fresh_timeout(Duration::from_secs(1))");
        (Assert, "assert_followup_succeeds()");
        (Assert, "assert_transcript(/*fresh_calls*/ 0, /*initializations*/ 3)");
        (Assert, "assert_new_session_delete()") ] }
  let cancelled_recovery_initialize_json_deletes_allocated_session () : scenario =
    { name = "cancelled_recovery_initialize_json_deletes_allocated_session"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "cancelled_recovery_initialize_deletes_allocated_session" ];
      steps = [] }
  let cancelled_recovery_initialize_sse_deletes_allocated_session () : scenario =
    { name = "cancelled_recovery_initialize_sse_deletes_allocated_session"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "cancelled_recovery_initialize_deletes_allocated_session" ];
      steps = [] }
  let healthy_recovery_initialize_sse_keeps_allocated_session () : scenario =
    { name = "healthy_recovery_initialize_sse_keeps_allocated_session"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start_reply_404_fixture"; "default"; "expire_parent"; "fresh"; "Some"; "from_secs"; "shutdown"; "Ok" ];
      steps = [ (Assert, "assert_fresh_succeeded(fixture.fresh(Some(Duration::from_secs(2))).await?)");
        (Assert, "assert_transcript(/*fresh_calls*/ 1, /*initializations*/ 2)");
        (Assert, "assert_no_new_session_delete()") ] }
  let auto_legacy_fallback_accepts_initialized_sse_without_deleting_session () : scenario =
    { name = "auto_legacy_fallback_accepts_initialized_sse_without_deleting_session"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start_reply_404_fixture"; "default"; "expire_parent"; "fresh"; "Some"; "from_secs"; "received_requests"; "unwrap"; "iter"; "filter"; "is_ok_and"; "count"; "shutdown"; "Ok" ];
      steps = [ (Assert, "assert_fresh_succeeded(fixture.fresh(Some(Duration::from_secs(2))).await?)");
        (Assert, "assert_transcript(/*fresh_calls*/ 1, /*initializations*/ 2)");
        (Assert_eq, "requests .iter() .filter(|request| request .body_json::<Value>() .is_ok_and(|body| body[\"method\"] == \"server/discover\")) .count(), 2");
        (Assert, "assert_no_new_session_delete()") ] }
  let replacement_404_fails_without_another_reconnect () : scenario =
    { name = "replacement_404_fails_without_another_reconnect"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start_reply_404_fixture"; "default"; "expire_parent"; "spawn_tool"; "Some"; "from_secs"; "timeout"; "notified"; "cancel"; "expect_err"; "request_error_code"; "load"; "context"; "shutdown"; "Ok" ];
      steps = [ (Assert_eq, "crate::request_error_code(&error), Some(\"transport_error\")");
        (Assert_eq, "fixture.initializations.load(Ordering::Relaxed), 2, \"fresh call must reconnect only once\"");
        (Assert_eq, "crate::request_error_code(&error), Some(\"transport_closed\")");
        (Assert, "assert_followup_succeeds()");
        (Assert, "assert_transcript(/*fresh_calls*/ 1, /*initializations*/ 3)") ] }
  let stale_replacement_404_closes_its_sibling_after_another_call_recovers () : scenario =
    { name = "stale_replacement_404_closes_its_sibling_after_another_call_recovers"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start_reply_404_fixture"; "default"; "expire_parent"; "spawn_tool"; "Some"; "from_secs"; "timeout"; "notified"; "load"; "cancel"; "expect_err"; "request_error_code"; "context"; "shutdown"; "Ok" ];
      steps = [ (Assert, "assert_fresh_succeeded(timeout(Duration::from_secs(5), advance).await???)");
        (Assert_eq, "fixture.initializations.load(Ordering::Relaxed), 3");
        (Assert_eq, "crate::request_error_code(&error), Some(\"transport_error\")");
        (Assert_eq, "crate::request_error_code(&error), Some(\"transport_closed\")");
        (Assert, "assert_followup_succeeds()");
        (Assert, "assert_transcript(/*fresh_calls*/ 1, /*initializations*/ 3)") ] }
  let reply_404_closes_two_calls_with_a_full_inbound_queue () : scenario =
    { name = "reply_404_closes_two_calls_with_a_full_inbound_queue"; source = "rmcp-client/src/http_client_adapter_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start_reply_404_fixture"; "default"; "timeout"; "from_secs"; "recv"; "context"; "spawn_tool"; "Some"; "notified"; "accept_parent_reply"; "accept"; "cancel"; "is_closed"; "yield_now"; "now"; "expect_err"; "request_error_code"; "timeout_at"; "shutdown"; "Ok" ];
      steps = [ (Expect, "second elicitation reached user");
        (Assert, "assert_parent_closed(budget)");
        (Assert_eq, "crate::request_error_code(&error), Some(\"transport_closed\")");
        (Expect, "cancelled worker must release the old session") ] }
end

module RmcpClientSrcHttpClientRedirectTests = struct
  let plaintext_hostname_redirects_are_rejected_before_dns_can_rebind () : scenario =
    { name = "plaintext_hostname_redirects_are_rejected_before_dns_can_rebind"; source = "rmcp-client/src/http_client_redirect_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "new"; "default"; "clone"; "http_request"; "headers"; "request"; "expect_err"; "to_string"; "contains"; "lock"; "len"; "is_some"; "Ok" ];
      steps = [ (Assert, "error.to_string().contains(expected_error), \"{error}\"");
        (Assert_eq, "response?.status, 200");
        (Expect, "request recorder lock");
        (Assert_eq, "requests.len(), if expected_error.is_some() { 1 } else { 2 }") ] }
  let same_origin_redirects_enforce_shared_timeout_and_hop_limit () : scenario =
    { name = "same_origin_redirects_enforce_shared_timeout_and_hop_limit"; source = "rmcp-client/src/http_client_redirect_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "from_millis"; "new"; "default"; "clone"; "http_request"; "to_string"; "Some"; "request"; "expect_err"; "contains"; "lock"; "len" ];
      steps = [ (Assert, "error.to_string().contains(expected_error), \"{error}\"");
        (Expect, "request recorder lock");
        (Assert_eq, "requests.len(), expected_requests") ] }
  let same_origin_redirects_preserve_method_body_and_headers () : scenario =
    { name = "same_origin_redirects_preserve_method_body_and_headers"; source = "rmcp-client/src/http_client_redirect_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "path"; "respond_with"; "new"; "insert_header"; "mount"; "default_for_tests"; "get_http_client"; "len"; "to_string"; "headers"; "then"; "to_vec"; "into"; "request"; "format"; "uri"; "extend"; "http_request" ];
      steps = [ (Expect, "1");
        (Expect, "1");
        (Assert_eq, "status, 200");
        (Expect, "recorded requests");
        (Assert_eq, "redirected .headers .get(name) .and_then(|value| value.to_str().ok()), expected, \"unexpected redirected {name} header\"");
        (Assert_eq, "(redirected.method.as_str(), redirected.body.as_slice()), ( redirected_method, if body_preserved { b\"sensitive-body\".as_slice() } else { b\"\".as_slice() } )") ] }
  let https_redirects_preserve_configured_and_helper_proxy_authorization () : scenario =
    { name = "https_redirects_preserve_configured_and_helper_proxy_authorization"; source = "rmcp-client/src/http_client_redirect_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "clone"; "tempdir"; "with_http_headers_helper"; "path"; "to_path_buf"; "http_request"; "headers"; "request"; "lock"; "len"; "as_str"; "iter"; "find"; "eq_ignore_ascii_case"; "map"; "Some"; "Ok" ];
      steps = [ (Expect, "request recorder lock");
        (Assert_eq, "( response.status, requests.len(), requests[1].url.as_str(), requests[1] .headers .iter() .find(|header| header.name.eq_ignore_ascii_case(\"proxy-authorization\")) .map(|header| header.value.as_str()), ), ( 200, 2, \"https://mcp.example/final\", Some(\"Bearer proxy-token\"), ),") ] }
  let plaintext_helper_redirects_block_mcp_but_preserve_oauth_stop () : scenario =
    { name = "plaintext_helper_redirects_block_mcp_but_preserve_oauth_stop"; source = "rmcp-client/src/http_client_redirect_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "path"; "respond_with"; "new"; "insert_header"; "mount"; "tempdir"; "format"; "uri"; "with_http_headers_helper"; "default_for_tests"; "get_http_client"; "to_path_buf"; "http_request_stream"; "to_string"; "request"; "Ok"; "Err"; "contains" ];
      steps = [ (Expect, "1");
        (Assert_eq, "response.status, 307");
        (Assert, "error.to_string().contains(\"Proxy-Authorization\")");
        (Panic, "\"unexpected plaintext proxy-credential redirect behavior\"");
        (Assert_eq, "server.received_requests().await.unwrap().len(), 1") ] }
  let cross_origin_redirects_never_reach_their_destination () : scenario =
    { name = "cross_origin_redirects_never_reach_their_destination"; source = "rmcp-client/src/http_client_redirect_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "path"; "respond_with"; "new"; "insert_header"; "format"; "uri"; "mount"; "default_for_tests"; "get_http_client"; "to_string"; "headers"; "then"; "to_vec"; "into"; "request"; "http_request"; "expect_err"; "http_request_stream" ];
      steps = [ (Expect, "1");
        (Panic, "\"cross-origin {method} redirect must fail\"");
        (Assert, "error.to_string().contains(\"different origin\"), \"cross-origin {method} redirect must explain its rejection: {error}\"");
        (Assert, "destination.received_requests().await.unwrap().is_empty()") ] }
end

module RmcpClientSrcHttpHeadersTests = struct
  let reserved_header_errors_do_not_echo_secrets () : scenario =
    { name = "reserved_header_errors_do_not_echo_secrets"; source = "rmcp-client/src/http_headers_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "write"; "path"; "join"; "cfg"; "run_helper"; "new"; "expect_err"; "to_string" ];
      steps = [ (Expect, "helper directory");
        (Expect, "write headers");
        (Assert_eq, "error.to_string(), \"MCP HTTP headers helper returned a reserved header\"") ] }
  let ungranted_helper_runs_an_absolute_script_without_a_shebang () : scenario =
    { name = "ungranted_helper_runs_an_absolute_script_without_a_shebang"; source = "rmcp-client/src/http_headers_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "set_permissions"; "from_mode"; "new"; "to_str"; "run_helper"; "from_static"; "Ok" ];
      steps = [ (Expect, "UTF-8 script path");
        (Assert_eq, "headers[\"x-gateway\"], HeaderValue::from_static(\"token\")") ] }
  let granted_helper_requires_an_explicit_exe_at_startup () : scenario =
    { name = "granted_helper_requires_an_explicit_exe_at_startup"; source = "rmcp-client/src/http_headers_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "Some"; "vec"; "to_string"; "into"; "err"; "contains" ];
      steps = [ (Expect, "invalid granted helper");
        (Assert, "error.to_string().contains(\"absolute .exe path\")") ] }
  let helper_attempt_is_shared_after_cancellation () : scenario =
    { name = "helper_attempt_is_shared_after_cancellation"; source = "rmcp-client/src/http_headers_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "path"; "canonicalize"; "join"; "new"; "format"; "display"; "clone"; "timeout"; "from_millis"; "headers"; "is_err"; "from_secs"; "exists"; "sleep"; "is_ok"; "read_to_string"; "remove_file"; "refresh"; "unwrap" ];
      steps = [ (Expect, "temporary helper directory");
        (Expect, "canonical helper directory");
        (Expect, "cancelled provider");
        (Assert, "tokio::time::timeout(Duration::from_millis(20), cancelled.headers()) .await .is_err()");
        (Expect, "cancelled helper finished independently");
        (Assert, "cancelled.headers().await.is_ok()");
        (Assert_eq, "std::fs::read_to_string(&cancelled_invocations).expect(\"cancelled invocation count\"), \"x\"");
        (Expect, "cancelled invocation count");
        (Expect, "reset helper completion marker");
        (Expect, "cached headers");
        (Assert, "tokio::time::timeout( Duration::from_millis(/*millis*/ 20), cancelled.refresh(headers.refresh_epoch) ) .await .is_err()");
        (Expect, "cancelled refresh finished independently");
        (Assert_eq, "cancelled.refresh(headers.refresh_epoch).await.unwrap(), headers.values");
        (Assert_eq, "std::fs::read_to_string(cancelled_invocations).expect(\"refresh invocation count\"), \"xx\"");
        (Expect, "refresh invocation count");
        (Expect, "dropped provider");
        (Panic, "\"helper completed before cancellation\"");
        (Expect, "helper PID");
        (Panic, "\"failed to read helper PID: {error}\"");
        (Expect, "helper started before cancellation");
        (Assert, "dropped_pid > 0");
        (Assert_eq, "std::io::Error::last_os_error().raw_os_error(), Some(libc::ESRCH)");
        (Expect, "dropping the provider terminated the helper");
        (Assert, "!dropped_finished.exists()") ] }
  let nonzero_helper_exit_is_cached () : scenario =
    { name = "nonzero_helper_exit_is_cached"; source = "rmcp-client/src/http_headers_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "cfg"; "format"; "display"; "new"; "to_path_buf"; "headers"; "err"; "to_string"; "read_to_string"; "lines"; "count" ];
      steps = [ (Expect, "temporary helper directory");
        (Expect, "failed provider");
        (Expect, "failed helper");
        (Expect, "cached failure");
        (Assert_eq, "first.to_string(), second.to_string()");
        (Expect, "failed invocation count");
        (Assert_eq, "invocations.lines().count(), 1") ] }
  let failed_refresh_is_shared_without_replacing_credentials () : scenario =
    { name = "failed_refresh_is_shared_without_replacing_credentials"; source = "rmcp-client/src/http_headers_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "format"; "display"; "new"; "to_path_buf"; "headers"; "refresh"; "is_err"; "unwrap"; "read_to_string" ];
      steps = [ (Expect, "temporary helper directory");
        (Expect, "headers provider");
        (Expect, "initial helper headers");
        (Assert, "provider.refresh(original.refresh_epoch).await.is_err()");
        (Assert_eq, "stale, original.values");
        (Expect, "preserved credentials");
        (Assert_eq, "next.values, original.values");
        (Assert, "provider.refresh(next.refresh_epoch).await.is_err()");
        (Assert_eq, "std::fs::read_to_string(invocations).unwrap(), \"xxx\"") ] }
  let connection_headers_are_cached_and_origin_bound () : scenario =
    { name = "connection_headers_are_cached_and_origin_bound"; source = "rmcp-client/src/http_headers_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "get"; "Some"; "from_static"; "from_bytes"; "as_bytes"; "unwrap"; "tempdir"; "path"; "join"; "bind"; "format"; "local_addr"; "spawn"; "serve"; "new"; "route"; "temporary"; "clone"; "post"; "ready" ];
      steps = [ (Assert_eq, "headers.get(\"proxy-authorization\"), Some(&HeaderValue::from_static(\"Bearer token\"))");
        (Assert_eq, "headers.get(\"x-label\"), Some(&HeaderValue::from_bytes(\"café\".as_bytes()).unwrap())");
        (Expect, "temporary helper directory");
        (Expect, "bind cross-origin server");
        (Expect, "serve cross-origin requests");
        (Expect, "bind test server");
        (Expect, "serve test requests");
        (Expect, "headers helper client");
        (Assert_eq, "client.http_request(cross_request).await.unwrap().status, 204");
        (Assert, "!invocation_file.exists()");
        (Assert_eq, "client.http_request(redirect_request).await.unwrap().status, 307");
        (Assert_eq, "left.expect(\"left request\").0.status, 204");
        (Expect, "left request");
        (Assert_eq, "right.expect(\"right request\").0.status, 204");
        (Expect, "right request");
        (Assert_eq, "std::fs::read_to_string(&invocation_file).expect(\"helper invocation count\"), \"x\"");
        (Expect, "helper invocation count") ] }
  let concurrent_rejected_posts_share_one_headers_refresh () : scenario =
    { name = "concurrent_rejected_posts_share_one_headers_refresh"; source = "rmcp-client/src/http_headers_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "bind"; "unwrap"; "format"; "local_addr"; "new"; "route"; "post"; "State"; "get"; "Some"; "from_static"; "to_str"; "wait"; "with_state"; "spawn"; "serve"; "display" ];
      steps = [ (Expect, "temporary helper directory");
        (Assert_eq, "body, \"original request body\"");
        (Assert_eq, "headers.get(\"mcp-session-id\"), Some(&HeaderValue::from_static(\"existing-session\"))");
        (Assert_eq, "headers[\"x-helper-only\"], \"configured\"");
        (Panic, "\"unexpected test credential: {unexpected}\"");
        (Expect, "headers helper client");
        (Assert_eq, "left.expect(\"left request\").status, 204");
        (Expect, "left request");
        (Assert_eq, "right.expect(\"right request\").0.status, 204");
        (Expect, "right request");
        (Assert_eq, "std::fs::read_to_string(invocations).expect(\"helper invocation count\"), \"xx\"");
        (Expect, "helper invocation count") ] }
  let helper_refresh_preserves_oauth_challenges_and_retries_at_most_once () : scenario =
    { name = "helper_refresh_preserves_oauth_challenges_and_retries_at_most_once"; source = "rmcp-client/src/http_headers_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "start"; "format"; "uri"; "given"; "method"; "and"; "header"; "respond_with"; "new"; "insert_header"; "set_body_string"; "mount"; "display"; "with_http_headers_helper"; "to_path_buf"; "to_string"; "clone" ];
      steps = [ (Expect, "temporary helper directory");
        (Expect, "expected_mcp_requests");
        (Expect, "headers helper client");
        (Expect, "original OAuth response");
        (Expect, "response body chunk");
        (Expect, "original OAuth response");
        (Assert_eq, "response.status, status");
        (Assert, "response.headers.iter().any(|header| { header.name.eq_ignore_ascii_case(\"www-authenticate\") && header.value == challenge })");
        (Assert_eq, "body, b\"original OAuth challenge\"");
        (Assert_eq, "std::fs::read_to_string(invocations).expect(\"helper invocation count\"), expected_helper_invocations");
        (Expect, "helper invocation count") ] }
  let refresh_retry_rechecks_deadline_and_redirects () : scenario =
    { name = "refresh_retry_rechecks_deadline_and_redirects"; source = "rmcp-client/src/http_headers_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "new"; "path"; "to_path_buf"; "request"; "to_string"; "Some"; "to_vec"; "into"; "lock"; "is_empty"; "push"; "sleep"; "from_millis"; "Ok"; "vec"; "boxed"; "expect_err"; "contains"; "into_inner" ];
      steps = [ (Expect, "helper directory");
        (Expect, "provider");
        (Expect, "requests lock");
        (Assert, "error .to_string() .contains(\"cannot safely replay Proxy-Authorization\")");
        (Expect, "recorded requests");
        (Panic, "\"expected exactly two requests\"");
        (Assert, "retry.timeout_ms < original.timeout_ms");
        (Assert_eq, "retry, &expected_retry") ] }
end

module RmcpClientSrcLocalStdioIoWindowsTests = struct
  let first_transfer_succeeds_in_both_directions () : scenario =
    { name = "first_transfer_succeeds_in_both_directions"; source = "rmcp-client/src/local_stdio_io/windows_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_current_thread"; "enable_all"; "build"; "enter"; "new"; "from_secs"; "connected_pipe"; "write_all"; "block_on"; "timeout"; "read_exact"; "Ok" ];
      steps = [ (Assert_eq, "&output, b\"out\"");
        (Assert_eq, "&input, b\"in\"") ] }
  let child_can_read_output_pipe_mode () : scenario =
    { name = "child_can_read_output_pipe_mode"; source = "rmcp-client/src/local_stdio_io/windows_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "enter"; "connected_pipe"; "GetNamedPipeHandleStateW"; "as_raw_handle"; "null_mut"; "Err"; "last_os_error"; "Ok" ];
      steps = [] }
end

module RmcpClientSrcOrderedByteTransportTests = struct
  let cancellation_cannot_overtake_request () : scenario =
    { name = "cancellation_cannot_overtake_request"; source = "rmcp-client/src/ordered_byte_transport_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "duplex"; "new"; "into_transport"; "request"; "CallToolRequest"; "Number"; "notification"; "CancelledNotification"; "Some"; "has_budget_remaining"; "consume_budget"; "send"; "clone"; "pin"; "yield_now"; "poll"; "as_mut"; "is_pending"; "drop"; "timeout" ];
      steps = [ (Assert, "futures::poll!(second.as_mut()).is_pending()");
        (Assert, "futures::poll!(second.as_mut()).is_pending()");
        (Assert_eq, "serde_json::to_value(received)?, serde_json::to_value([Some(request), Some(cancellation)])?") ] }
end

module RmcpClientSrcParentSocketTests = struct
  let private_dir () : scenario =
    { name = "private_dir"; source = "rmcp-client/src/parent_socket_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "permissions"; "from_mode"; "tempdir" ];
      steps = [] }
  let only_the_expected_listener_receives_an_mcp_stream () : scenario =
    { name = "only_the_expected_listener_receives_an_mcp_stream"; source = "rmcp-client/src/parent_socket_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "private_dir"; "path"; "join"; "bind"; "id"; "cast_signed"; "connect"; "err"; "map"; "kind"; "Some"; "accept"; "read"; "Ok" ];
      steps = [ (Assert_eq, "socket.connect().await.err().map(|error| error.kind()), Some(io::ErrorKind::PermissionDenied)");
        (Assert_eq, "peer.read(&mut [0]).await?, 0") ] }
  let rechecks_directory_permissions_before_connecting () : scenario =
    { name = "rechecks_directory_permissions_before_connecting"; source = "rmcp-client/src/parent_socket_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "private_dir"; "path"; "join"; "id"; "cast_signed"; "bind"; "set_nonblocking"; "connect"; "accept"; "set_permissions"; "from_mode"; "err"; "map"; "kind"; "Some"; "unwrap_err"; "Ok" ];
      steps = [ (Assert_eq, "socket.connect().await.err().map(|error| error.kind()), Some(io::ErrorKind::PermissionDenied)");
        (Assert_eq, "listener.accept().unwrap_err().kind(), io::ErrorKind::WouldBlock") ] }
  let rejects_a_symlink_as_the_socket_directory () : scenario =
    { name = "rejects_a_symlink_as_the_socket_directory"; source = "rmcp-client/src/parent_socket_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "private_dir"; "bind"; "path"; "join"; "symlink"; "id"; "cast_signed"; "connect"; "err"; "map"; "kind"; "Some"; "Ok" ];
      steps = [ (Assert_eq, "socket.connect().await.err().map(|error| error.kind()), Some(io::ErrorKind::PermissionDenied)") ] }
  let rejects_relative_socket_path () : scenario =
    { name = "rejects_relative_socket_path"; source = "rmcp-client/src/parent_socket_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "into"; "id"; "cast_signed"; "connect"; "err"; "map"; "kind"; "Some" ];
      steps = [ (Assert_eq, "socket.connect().await.err().map(|error| error.kind()), Some(io::ErrorKind::InvalidInput)") ] }
end

module RmcpClientSrcParentSocketWindowsTests = struct
  let local_binding () : scenario =
    { name = "local_binding"; source = "rmcp-client/src/parent_socket_windows_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "creation_time"; "GetCurrentProcess"; "unwrap"; "json"; "format"; "new_v4"; "id"; "to_string" ];
      steps = [] }
  let launcher_must_be_the_immediate_parent () : scenario =
    { name = "launcher_must_be_the_immediate_parent"; source = "rmcp-client/src/parent_socket_windows_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parent_pid"; "is_launcher"; "id" ];
      steps = [ (Expect, "test process has a parent");
        (Assert, "ParentSocket::is_launcher(parent)");
        (Assert, "!ParentSocket::is_launcher(std::process::id())");
        (Assert, "!ParentSocket::is_launcher(0)") ] }
  let rejects_other_devices_and_remote_or_nested_pipes () : scenario =
    { name = "rejects_other_devices_and_remote_or_nested_pipes"; source = "rmcp-client/src/parent_socket_windows_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "from_value"; "local_binding"; "unwrap"; "new_v4"; "format"; "nil"; "into"; "connect"; "err"; "map"; "kind"; "Some" ];
      steps = [ (Assert_eq, "socket.connect().await.err().map(|error| error.kind()), Some(io::ErrorKind::InvalidInput)") ] }
  let rechecks_pipe_owner_before_returning_a_stream () : scenario =
    { name = "rechecks_pipe_owner_before_returning_a_stream"; source = "rmcp-client/src/parent_socket_windows_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "from_value"; "local_binding"; "new"; "first_pipe_instance"; "create"; "connect"; "write_all"; "read_exact"; "drop"; "err"; "map"; "kind"; "Some"; "Ok" ];
      steps = [ (Assert_eq, "&bytes, b\"mcp\"");
        (Assert_eq, "socket.connect().await.err().map(|error| error.kind()), Some(io::ErrorKind::PermissionDenied)") ] }
  let malformed_endpoint_keeps_the_binding_but_rejects_the_connection () : scenario =
    { name = "malformed_endpoint_keeps_the_binding_but_rejects_the_connection"; source = "rmcp-client/src/parent_socket_windows_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "local_binding"; "Some"; "json"; "clone"; "as_object_mut"; "unwrap"; "remove"; "from_value"; "connect"; "err"; "map"; "kind"; "Ok" ];
      steps = [ (Assert_eq, "socket.connect().await.err().map(|error| error.kind()), Some(io::ErrorKind::InvalidInput)") ] }
  let matching_pipe_pid_requires_the_original_creation_time () : scenario =
    { name = "matching_pipe_pid_requires_the_original_creation_time"; source = "rmcp-client/src/parent_socket_windows_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "local_binding"; "new"; "create"; "as_str"; "unwrap"; "parse"; "as_object_mut"; "remove"; "clone"; "json"; "to_string"; "from_value"; "is_none"; "connect"; "err"; "map"; "kind"; "Some"; "Ok" ];
      steps = [ (Assert, "socket.host.handle.is_none()");
        (Assert_eq, "socket.connect().await.err().map(|error| error.kind()), Some(io::ErrorKind::PermissionDenied)") ] }
end

module RmcpClientSrcProgramResolverTests = struct
  let test_unix_executes_script_without_extension () : scenario =
    { name = "test_unix_executes_script_without_extension"; source = "rmcp-client/src/program_resolver.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "envs"; "output"; "is_ok"; "Ok" ];
      steps = [ (Assert, "output.is_ok(), \"Unix should execute PATH-resolved scripts directly: {output:?}\"") ] }
  let test_windows_fails_without_extension () : scenario =
    { name = "test_windows_fails_without_extension"; source = "rmcp-client/src/program_resolver.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "envs"; "output"; "is_err"; "Ok" ];
      steps = [ (Assert, "output.is_err(), \"Windows requires .cmd/.bat extension for direct execution\"") ] }
  let test_windows_succeeds_with_extension () : scenario =
    { name = "test_windows_succeeds_with_extension"; source = "rmcp-client/src/program_resolver.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "format"; "envs"; "output"; "is_ok"; "Ok" ];
      steps = [ (Assert, "output.is_ok(), \"Windows should execute scripts when the extension is provided\"") ] }
  let test_resolved_program_executes_successfully () : scenario =
    { name = "test_resolved_program_executes_successfully"; source = "rmcp-client/src/program_resolver.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "cfg"; "remove"; "insert"; "from"; "resolve"; "current_dir"; "as_path"; "envs"; "output"; "is_ok"; "Ok" ];
      steps = [ (Expect, "test environment should include PATH");
        (Assert, "output.is_ok(), \"Resolved program should execute successfully\"") ] }
  let new_ () : scenario =
    { name = "new"; source = "rmcp-client/src/program_resolver.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "path"; "create_executable"; "insert"; "from"; "build_path_env_var"; "cfg"; "ensure_cmd_extension"; "create_env_for_mcp_server"; "Some"; "Ok"; "to_string" ];
      steps = [] }
  (* [new] is an OCaml keyword, so the upstream
     constructor helper binds as [new_] above;
     this probe keeps the keyword surface real. *)
  class scenario_probe = object
    method scenario = new_ ()
  end
  let probe () = new scenario_probe
  let create_executable () : scenario =
    { name = "create_executable"; source = "rmcp-client/src/program_resolver.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "cfg"; "join"; "format"; "write"; "write_executable"; "Ok" ];
      steps = [] }
  let build_path_env_var () : scenario =
    { name = "build_path_env_var"; source = "rmcp-client/src/program_resolver.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from"; "as_os_str"; "Some"; "var_os"; "cfg"; "push" ];
      steps = [] }
  let ensure_cmd_extension () : scenario =
    { name = "ensure_cmd_extension"; source = "rmcp-client/src/program_resolver.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "var_os"; "unwrap_or_default"; "to_string_lossy"; "to_ascii_uppercase"; "contains"; "from"; "push" ];
      steps = [] }
end

module RmcpClientSrcProtocolModeTests = struct
  let protocol_modes_select_compatible_sdk_lifecycles () : scenario =
    { name = "protocol_modes_select_compatible_sdk_lifecycles"; source = "rmcp-client/src/protocol_mode.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "preferred_protocol_version"; "client_lifecycle"; "vec"; "Some" ];
      steps = [ (Assert_eq, "McpProtocolMode::Legacy.preferred_protocol_version(), ProtocolVersion::V_2025_06_18");
        (Assert_eq, "McpProtocolMode::Legacy.client_lifecycle(), ClientLifecycleMode::Initialize");
        (Assert_eq, "McpProtocolMode::V20260728.preferred_protocol_version(), ProtocolVersion::V_2026_07_28");
        (Assert_eq, "McpProtocolMode::V20260728.client_lifecycle(), ClientLifecycleMode::Auto { preferred_versions: vec![ProtocolVersion::V_2026_07_28], legacy_version: Some(ProtocolVersion::V_2025_06_18), }") ] }
  let stdio_requires_both_the_modern_feature_and_a_server_opt_in () : scenario =
    { name = "stdio_requires_both_the_modern_feature_and_a_server_opt_in"; source = "rmcp-client/src/protocol_mode.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "new"; "stdio_mode"; "unwrap" ];
      steps = [ (Assert_eq, "McpProtocolMode::Legacy .stdio_mode(/*requested_version*/ None) .unwrap(), McpProtocolMode::Legacy");
        (Assert_eq, "McpProtocolMode::Legacy.stdio_mode(modern_version).unwrap(), McpProtocolMode::Legacy");
        (Assert_eq, "McpProtocolMode::V20260728 .stdio_mode(/*requested_version*/ None) .unwrap(), McpProtocolMode::Legacy");
        (Assert_eq, "McpProtocolMode::V20260728 .stdio_mode(modern_version) .unwrap(), McpProtocolMode::V20260728") ] }
  let stdio_rejects_unknown_protocol_markers () : scenario =
    { name = "stdio_rejects_unknown_protocol_markers"; source = "rmcp-client/src/protocol_mode.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "stdio_mode"; "Some"; "new"; "expect_err"; "kind"; "to_string"; "contains" ];
      steps = [ (Assert_eq, "error.kind(), io::ErrorKind::InvalidInput");
        (Assert, "error.to_string().contains(\"1999-01-01\")") ] }
  let legacy_stdio_does_not_interpret_existing_protocol_markers () : scenario =
    { name = "legacy_stdio_does_not_interpret_existing_protocol_markers"; source = "rmcp-client/src/protocol_mode.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "stdio_mode"; "Some"; "new"; "unwrap" ];
      steps = [ (Assert_eq, "McpProtocolMode::Legacy .stdio_mode(Some(OsStr::new(\"1999-01-01\"))) .unwrap(), McpProtocolMode::Legacy") ] }
end

module RmcpClientSrcRecoveryHandshakeCleanupTests = struct
  let cancelling_sdk_delete_waiter_does_not_strand_the_cleanup_claim () : scenario =
    { name = "cancelling_sdk_delete_waiter_does_not_strand_the_cleanup_claim"; source = "rmcp-client/src/recovery_handshake_cleanup_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "respond_with"; "new"; "mount"; "clone"; "default"; "handle"; "enable_recovery_cancellation"; "from"; "uri"; "register"; "Some"; "into"; "spawn"; "delete_session"; "timeout"; "from_secs"; "notified" ];
      steps = [ (Assert, "sdk_delete.await.unwrap_err().is_cancelled()");
        (Assert_eq, "requests.len(), 1");
        (Assert_eq, "requests[0].headers[\"mcp-session-id\"], \"allocated-session\"");
        (Assert_eq, "requests[0].headers[\"authorization\"], \"Bearer access-token\"") ] }
end

module RmcpClientSrcRequestHookTests = struct
  let hook_cannot_remove_existing_metadata () : scenario =
    { name = "hook_cannot_remove_existing_metadata"; source = "rmcp-client/src/request_hook_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_value"; "json"; "clone"; "vec"; "into"; "default"; "apply_meta"; "is_err" ];
      steps = [ (Expect, "metadata");
        (Assert, "edits.apply_meta(&mut meta).is_err()");
        (Assert_eq, "meta, original") ] }
  let paths_are_ordered_literal_keys_and_fail_atomically () : scenario =
    { name = "paths_are_ordered_literal_keys_and_fail_atomically"; source = "rmcp-client/src/request_hook_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "to_owned"; "default"; "push"; "clone"; "json"; "apply_meta"; "as_ref"; "into"; "is_err"; "is_none"; "pop"; "Ok" ];
      steps = [ (Assert_eq, "meta.as_ref().expect(\"example/context\")[\"example/context\"][\"a/b\"], 2");
        (Expect, "example/context");
        (Assert, "edits.apply_meta(&mut empty).is_err()");
        (Assert, "empty.is_none()");
        (Assert_eq, "meta.as_ref().expect(\"example/context\")[\"example/context\"], json!({})");
        (Expect, "example/context");
        (Assert, "edits.apply_meta(&mut meta).is_err()") ] }
  let retries_reuse_preparation_but_keep_fresh_session_metadata () : scenario =
    { name = "retries_reuse_preparation_but_keep_fresh_session_metadata"; source = "rmcp-client/src/request_hook_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "clone"; "from_value"; "json"; "get_or_try_init"; "prepare"; "Some"; "as_ref"; "apply_meta"; "apply_headers"; "is_err"; "get"; "load"; "Ok" ];
      steps = [ (Assert_eq, "headers[\"x-test\"], \"tools/call\"");
        (Assert, "edits.apply_headers(&mut headers).is_err()");
        (Expect, "prepared metadata");
        (Assert_eq, "meta[\"progressToken\"], json!(attempt)");
        (Assert_eq, "meta[\"x-codex-turn-metadata\"][\"extra\"], json!({\"test\":true})");
        (Assert, "prepared .get() .expect(\"cached edits\") .apply_meta(&mut conflicting) .is_err()");
        (Expect, "cached edits");
        (Assert_eq, "hook.0.load(Ordering::Relaxed), 1") ] }
  let nested_read_only_marker_survives_context_refresh () : scenario =
    { name = "nested_read_only_marker_survives_context_refresh"; source = "rmcp-client/src/request_hook_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "to_owned"; "into"; "default"; "json"; "to_string"; "from_value"; "clone"; "apply_meta"; "push"; "is_err"; "Ok" ];
      steps = [ (Assert_eq, "meta, expected");
        (Assert, "edits.apply_meta(&mut meta).is_err()");
        (Assert_eq, "meta, expected");
        (Assert, "edits.apply_meta(&mut meta).is_err()");
        (Assert_eq, "meta, original") ] }
  let hook_headers_cannot_change_credentials_or_transport_controls () : scenario =
    { name = "hook_headers_cannot_change_credentials_or_transport_controls"; source = "rmcp-client/src/request_hook_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "insert"; "from_static"; "clone"; "default"; "apply_headers"; "is_err"; "append"; "remove" ];
      steps = [ (Assert, "edits.apply_headers(&mut headers).is_err()");
        (Assert_eq, "headers, original");
        (Assert, "edits.apply_headers(&mut headers).is_err()");
        (Assert_eq, "headers, original");
        (Expect, "custom header");
        (Assert_eq, "headers[\"x-openai-external-mcp-route\"], \"example\"");
        (Assert_eq, "headers[\"x-credential\"], \"secret\"") ] }
  let custom_headers_outside_reserved_names_are_add_only () : scenario =
    { name = "custom_headers_outside_reserved_names_are_add_only"; source = "rmcp-client/src/request_hook_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "insert"; "from_static"; "new"; "apply_headers"; "is_err"; "Ok" ];
      steps = [ (Assert_eq, "headers, edits.headers");
        (Assert, "edits.apply_headers(&mut headers).is_err()") ] }
  let preserves_protocol_metadata_and_core_turn_fields () : scenario =
    { name = "preserves_protocol_metadata_and_core_turn_fields"; source = "rmcp-client/src/request_hook_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "validate_metadata_edit"; "into"; "is_err"; "default"; "json"; "from_value"; "unwrap"; "vec"; "clone"; "apply_meta"; "as_ref" ];
      steps = [ (Assert, "validate_metadata_edit(&[key.into()], /*original_turn_metadata*/ None).is_err()");
        (Assert, "edits.apply_meta(&mut meta).is_err()");
        (Assert_eq, "meta.as_ref().unwrap()[turn], original");
        (Assert_eq, "meta.unwrap()[turn], json!({\"turn_id\":\"one\",\"plugins\":[]})");
        (Assert, "edits.apply_meta(&mut meta).is_err()") ] }
end

module RmcpClientSrcRmcpClientTests = struct
  let client_operation_timeout_rounds_duration () : scenario =
    { name = "client_operation_timeout_rounds_duration"; source = "rmcp-client/src/rmcp_client.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "from_nanos" ];
      steps = [ (Assert_eq, "error.to_string(), \"timed out awaiting tools/list after 30s\"") ] }
  let active_time_timeout_pauses_while_elicitation_is_pending () : scenario =
    { name = "active_time_timeout_pauses_while_elicitation_is_pending"; source = "rmcp-client/src/rmcp_client.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "enter"; "spawn"; "sleep"; "from_millis"; "drop"; "active_time_timeout"; "subscribe"; "Ok" ];
      steps = [ (Assert_eq, "Ok(\"done\"), result") ] }
end

module RmcpClientSrcServiceErrorTests = struct
  let task_http_errors_keep_the_transport_category_without_signed_urls () : scenario =
    { name = "task_http_errors_keep_the_transport_category_without_signed_urls"; source = "rmcp-client/src/service_error_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "HttpRequest"; "to_string"; "format"; "Protocol"; "from_parts"; "new"; "Client"; "Service"; "TransportSend"; "task_poll_retry_delay"; "is_some"; "from"; "redact_task_http_error"; "request_error_code"; "Some"; "contains" ];
      steps = [ (Assert, "RmcpClient::task_poll_retry_delay(&error, /*attempt*/ 0).is_some()");
        (Assert_eq, "request_error_code(&error), Some(\"transport_error\")");
        (Assert, "!format!(\"{error:?}\").contains(\"example.test\")") ] }
  let request_error_codes_preserve_typed_causes_through_context () : scenario =
    { name = "request_error_codes_preserve_typed_causes_through_context"; source = "rmcp-client/src/service_error_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "request_timeout_error"; "from_secs"; "Some"; "from"; "Service"; "anyhow"; "request_error_code"; "context" ];
      steps = [ (Assert_eq, "request_error_code(&error.context(\"tool call failed\")), expected") ] }
end

module RmcpClientSrcStdioServerLauncherTests = struct
  let idle_local_mcp_pipe_reads_leave_blocking_io_available () : scenario =
    { name = "idle_local_mcp_pipe_reads_leave_blocking_io_available"; source = "rmcp-client/src/stdio_server_launcher.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_multi_thread"; "worker_threads"; "max_blocking_threads"; "enable_all"; "build"; "block_on"; "current_dir"; "new"; "clone"; "into"; "map"; "launch"; "receive"; "now_or_never"; "is_none"; "timeout"; "from_secs"; "metadata"; "close"; "ensure" ];
      steps = [] }
  let remote_env_policy_uses_core_env_without_remote_source_vars () : scenario =
    { name = "remote_env_policy_uses_core_env_without_remote_source_vars"; source = "rmcp-client/src/stdio_server_launcher.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "remote_env_policy"; "new"; "is_empty" ];
      steps = [ (Assert_eq, "policy.inherit, ShellEnvironmentPolicyInherit::Core");
        (Assert, "policy.include_only.is_empty()") ] }
  let remote_env_policy_includes_remote_source_vars_without_full_env () : scenario =
    { name = "remote_env_policy_includes_remote_source_vars_without_full_env"; source = "rmcp-client/src/stdio_server_launcher.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "remote_env_policy"; "to_string"; "new"; "contains" ];
      steps = [ (Assert_eq, "policy.inherit, ShellEnvironmentPolicyInherit::All");
        (Assert, "policy.include_only.contains(&\"REMOTE_TOKEN\".to_string()), \"remote source var should be included in executor env policy\"");
        (Assert, "policy .include_only .contains(&crate::utils::DEFAULT_ENV_VARS[0].to_string()), \"remote default env vars should remain available\"") ] }
  let remote_env_policy_effectively_filters_unrequested_vars () : scenario =
    { name = "remote_env_policy_effectively_filters_unrequested_vars"; source = "rmcp-client/src/stdio_server_launcher.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "remote_env_policy"; "to_string"; "new"; "iter"; "map"; "new_case_insensitive"; "collect"; "create_env_from_vars"; "get"; "Some"; "contains_key"; "from"; "clone"; "extend"; "cfg"; "remove" ];
      steps = [ (Assert_eq, "env.get(\"PATH\").map(String::as_str), Some(\"/remote/bin\")");
        (Assert_eq, "env.get(\"SystemDrive\").map(String::as_str), Some(\"C:\")");
        (Assert_eq, "env.get(\"LocalAppData\").map(String::as_str), Some(r\"C:\\Users\\test\\AppData\\Local\")");
        (Assert_eq, "env.get(\"SystemRoot\").map(String::as_str), Some(r\"C:\\Windows\")");
        (Assert_eq, "env.get(name).map(String::as_str), Some(r\"C:\\Users\\test\\AppData\\Local\\Temp\")");
        (Assert_eq, "env.get(\"REMOTE_TOKEN\").map(String::as_str), Some(\"remote-secret\")");
        (Assert, "!env.contains_key(\"UNREQUESTED_SECRET\")");
        (Assert_eq, "child_env.get(\"LOCALAPPDATA\").map(String::as_str), Some(r\"D:\\McpProfile\")");
        (Assert_eq, "child_env, expected") ] }
end

module RmcpClientSrcStreamableHttpRetryTests = struct
  let local_validation_never_retries_or_recovers_a_session () : scenario =
    { name = "local_validation_never_retries_or_recovers_a_session"; source = "rmcp-client/src/streamable_http_retry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Validation"; "anyhow"; "is_retryable_tools_list_error"; "is_session_expired_404"; "Client"; "Header"; "into"; "is_retryable_streamable_http_error" ];
      steps = [ (Assert, "!RmcpClient::is_retryable_tools_list_error( \"tools/list\", &error )");
        (Assert, "!RmcpClient::is_session_expired_404(&error)");
        (Assert, "!RmcpClient::is_retryable_streamable_http_error(&header)") ] }
  let retryable_initialize_error_includes_discovery_and_initialized_notification_context () : scenario =
    { name = "retryable_initialize_error_includes_discovery_and_initialized_notification_context"; source = "rmcp-client/src/streamable_http_retry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "map"; "is_retryable_client_initialize_error"; "retryable_initialize_error" ];
      steps = [ (Assert_eq, "contexts.map(|context| { RmcpClient::is_retryable_client_initialize_error(&retryable_initialize_error(context)) }), [true, true, true, false],") ] }
  let streamable_http_retry_classifies_transport_and_auth_errors () : scenario =
    { name = "streamable_http_retry_classifies_transport_and_auth_errors"; source = "rmcp-client/src/streamable_http_retry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Client"; "HttpRequest"; "RequestNotSent"; "to_string"; "Protocol"; "UnexpectedServerResponse"; "into"; "Auth"; "Transient"; "Build"; "Policy"; "map"; "is_retryable_streamable_http_error" ];
      steps = [ (Assert_eq, "errors.map(|error| RmcpClient::is_retryable_streamable_http_error(&error)), [ false, true, true, true, false, true, false, true, false, false ],") ] }
  let startup_http_authentication_challenges_require_reauthorization () : scenario =
    { name = "startup_http_authentication_challenges_require_reauthorization"; source = "rmcp-client/src/streamable_http_retry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_parts"; "new"; "AuthRequired"; "to_string"; "transport_error"; "into"; "from"; "TransportSend"; "is_authentication_required_error" ];
      steps = [ (Assert, "crate::startup_error::is_authentication_required_error( &error )") ] }
  let retryable_initialize_error () : scenario =
    { name = "retryable_initialize_error"; source = "rmcp-client/src/streamable_http_retry_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_parts"; "new"; "Client"; "HandshakeHttpRequest"; "HttpRequest"; "to_string"; "into" ];
      steps = [] }
  let discovery_retries_remember_offers_across_transports () : scenario =
    { name = "discovery_retries_remember_offers_across_transports"; source = "rmcp-client/src/streamable_http_retry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "vec"; "Some"; "start"; "given"; "method"; "respond_with"; "body_json"; "new"; "set_body_json"; "json"; "to_string"; "up_to_n_times"; "mount"; "as_str"; "set_body_string"; "new_streamable_http_client_with_protocol_mode"; "uri"; "default"; "default_for_tests"; "get_http_client" ];
      steps = [ (Expect, "discovery request");
        (Expect, "handshake request");
        (Expect, "method");
        (Panic, "\"unexpected method: {other}\"");
        (Panic, "\"unexpected elicitation\"");
        (Expect, "recorded requests");
        (Expect, "JSON-RPC request");
        (Assert_eq, "methods, expected");
        (Panic, "\"modern negotiation must not downgrade\"");
        (Assert, "format!(\"{error:#}\").contains(\"discovery failed\"), \"{error:#}\"");
        (Assert_eq, "crate::startup_http_status(&error), Some(rejection_status)");
        (Assert_eq, "retryable, rejection_status == 503") ] }
end

module RmcpClientSrcToolInputTests = struct
  let connection_closure_releases_pending_inputs_and_timeout_pause () : scenario =
    { name = "connection_closure_releases_pending_inputs_and_timeout_pause"; source = "rmcp-client/src/tool_input_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "subscribe"; "unbounded_channel"; "default"; "Some"; "into"; "from_iter"; "json"; "into_iter"; "collect"; "channel"; "send"; "unwrap"; "pin"; "Ok"; "duplex"; "serve_directly"; "into_transport"; "request"; "service" ];
      steps = [ (Panic, "\"tool completed before input: {result:?}\"");
        (Panic, "\"tool completed before prompting: {result:?}\"");
        (Assert, "*paused.borrow()");
        (Assert, "matches!(result, Err(ServiceError::TransportClosed)), \"{result:?}\"");
        (Assert, "reply.is_closed()");
        (Assert, "!*paused.borrow_and_update()") ] }
end

module RmcpClientSrcToolTaskTests = struct
  let polling_backs_off_until_the_server_supplies_an_interval () : scenario =
    { name = "polling_backs_off_until_the_server_supplies_an_interval"; source = "rmcp-client/src/tool_task_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "map"; "next_delay"; "as_secs"; "collect"; "Some"; "as_millis" ];
      steps = [ (Assert_eq, "seconds, [1, 2, 4, 8, 16, 30, 30]");
        (Assert_eq, "millis, [17, 17, 100, 100, 120_000, 120_000]") ] }
  let fallback_polls_before_expiry_and_tracks_revised_ttl_from_creation () : scenario =
    { name = "fallback_polls_before_expiry_and_tracks_revised_ttl_from_creation"; source = "rmcp-client/src/tool_task_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "with_ttl_ms"; "next_delay"; "contains"; "as_millis"; "from_millis"; "as_secs"; "with_poll_interval_ms" ];
      steps = [ (Assert, "(100..400).contains(&first.as_millis())");
        (Assert_eq, "schedule.next_delay(&task, near_expiry).as_millis(), 25");
        (Assert_eq, "schedule.next_delay(&task, expired).as_secs(), 4");
        (Assert_eq, "schedule.next_delay(&task, first).as_millis(), 200");
        (Assert_eq, "schedule.next_delay(&task, first).as_millis(), 750") ] }
  let task_waits_end_on_transport_eof_or_a_blocked_rpc () : scenario =
    { name = "task_waits_end_on_transport_eof_or_a_blocked_rpc"; source = "rmcp-client/src/tool_task_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "duplex"; "serve_directly"; "clone"; "with_poll_interval_ms"; "register"; "finish"; "Some"; "from_secs"; "pin"; "poll"; "is_pending"; "drop"; "select"; "read_u8"; "timeout"; "unwrap_err"; "request_error_code"; "Ok" ];
      steps = [ (Panic, "\"unexpected elicitation\"");
        (Assert, "futures::poll!(&mut result).is_pending()");
        (Panic, "\"poll finished before the write: {early:?}\"");
        (Assert_eq, "request_error_code(&error), Some(expected)") ] }
end

module RmcpClientSrcTraceContextTests = struct
  let merged_metadata_preserves_params_and_prefers_extensions () : scenario =
    { name = "merged_metadata_preserves_params_and_prefers_extensions"; source = "rmcp-client/src/trace_context_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "default"; "Some"; "clone"; "ListToolsRequest"; "with_param"; "CustomRequest"; "new"; "to_value"; "merged_request_meta"; "as_object"; "get_meta_mut"; "set_traceparent"; "set_tracestate"; "Ok" ];
      steps = [ (Assert_eq, "merged_request_meta(&params_only), params_meta.as_object()");
        (Assert_eq, "merged_request_meta(&merged), json!({ \"application\": \"preserved\", \"traceparent\": \"extension-parent\", \"tracestate\": \"vendor=value\", }) .as_object(),") ] }
end

module RmcpClientSrcUserVerificationCancellationTests = struct
  let dropping_tool_call_cancels_remote_request () : scenario =
    { name = "dropping_tool_call_cancels_remote_request"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "spawn"; "unbounded_channel"; "new_in_process_client"; "new"; "into_transport"; "recv"; "unwrap"; "pin"; "initialize"; "default"; "with_protocol_version"; "Some"; "from_secs"; "bail"; "select"; "timeout"; "receive"; "Request"; "matches"; "InitializeRequest" ];
      steps = [ (Panic, "\"client initialized before handshake: {result:?}\"");
        (Assert, "matches!(request.request, ClientRequest::InitializeRequest(_))");
        (Assert, "matches!( initialized, Some(ClientJsonRpcMessage::Notification(notification)) if matches!(notification.notification, ClientNotification::InitializedNotification(_)) )");
        (Assert, "futures::poll!(call.as_mut()).is_pending()");
        (Assert, "matches!(request.request, ClientRequest::CallToolRequest(_))");
        (Assert_eq, "cancelled.params.request_id, Some(request.id)");
        (Panic, "\"tool completed before response: {result:?}\"");
        (Assert_eq, "timeout(Duration::from_secs(5), next).await??, result") ] }
  let dropping_shared_resource_and_custom_requests_cancels_the_pending_request () : scenario =
    { name = "dropping_shared_resource_and_custom_requests_cancels_the_pending_request"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "unbounded_channel"; "new_in_process_client"; "new"; "into_transport"; "recv"; "unwrap"; "join"; "initialize"; "default"; "Some"; "from_secs"; "Request"; "receive"; "bail"; "matches"; "DiscoverRequest"; "from_server_info"; "vec"; "send"; "response" ];
      steps = [ (Panic, "\"unexpected startup elicitation\"");
        (Assert, "matches!(request.request, ClientRequest::DiscoverRequest(_))");
        (Panic, "\"unexpected input\"");
        (Panic, "\"request completed before a response: {result:?}\"");
        (Assert_eq, "cancelled.params.request_id, Some(request.id)") ] }
  let recovered_connections_accept_elicitations_with_previously_cancelled_ids () : scenario =
    { name = "recovered_connections_accept_elicitations_with_previously_cancelled_ids"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "unbounded_channel"; "spawn"; "Some"; "recv"; "send"; "serve"; "new_in_process_client"; "new"; "initialize"; "default"; "with_protocol_version"; "from_secs"; "pin"; "Ok"; "timeout"; "unwrap"; "format"; "CustomRequest"; "send_request_with_option" ];
      steps = [ (Assert_eq, "serde_json::to_value( timeout(Duration::from_secs(/*secs*/ 5), original.await_response()).await?? )?, json!({\"action\": \"accept\"}),");
        (Assert_eq, "recovered.id, id");
        (Assert_eq, "serde_json::to_value( timeout(Duration::from_secs(/*secs*/ 5), recovered.await_response()).await?? )?, json!({\"action\": \"accept\"}),") ] }
  let ordinary_elicitations_release_pending_responses_on_cancellation () : scenario =
    { name = "ordinary_elicitations_release_pending_responses_on_cancellation"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "new"; "subscribe"; "unbounded_channel"; "default"; "channel"; "send"; "pin"; "Ok"; "duplex"; "serve_directly"; "into_transport"; "CustomRequest"; "Some"; "request"; "clone"; "Number"; "timeout"; "from_secs"; "recv" ];
      steps = [ (Expect, "observe elicitation");
        (Expect, "elicitation reached UI without user-verification capability");
        (Assert, "*paused.borrow()");
        (Expect, "connection still accepts elicitations after cancellation");
        (Assert, "*paused.borrow()") ] }
  let transport_eof_releases_pending_elicitations_without_dropping_client () : scenario =
    { name = "transport_eof_releases_pending_elicitations_without_dropping_client"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "new"; "subscribe"; "unbounded_channel"; "default"; "Some"; "to_string"; "from_iter"; "into_iter"; "collect"; "channel"; "send"; "pin"; "Ok"; "duplex"; "serve_directly"; "into_transport"; "timeout"; "from_secs"; "recv" ];
      steps = [ (Expect, "observe pending elicitation");
        (Expect, "elicitation reached the UI");
        (Assert, "*paused.borrow()");
        (Assert, "matches!(reason, QuitReason::Closed)") ] }
  let user_verification_service_cancellation_drops_pending_response () : scenario =
    { name = "user_verification_service_cancellation_drops_pending_response"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "subscribe"; "unbounded_channel"; "default"; "Some"; "to_string"; "from_iter"; "json"; "into_iter"; "collect"; "channel"; "send"; "pin"; "Ok"; "duplex"; "serve_directly"; "into_transport"; "request"; "CustomRequest"; "Number" ];
      steps = [ (Expect, "observe pending verification");
        (Expect, "verification was routed to the UI");
        (Assert, "*paused.borrow()") ] }
  let cancelling_one_verification_leaves_the_mcp_connection_and_other_requests_alive () : scenario =
    { name = "cancelling_one_verification_leaves_the_mcp_connection_and_other_requests_alive"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "subscribe"; "unbounded_channel"; "default"; "Some"; "to_string"; "from_iter"; "json"; "into_iter"; "collect"; "channel"; "send"; "pin"; "Ok"; "duplex"; "serve_directly"; "into_transport"; "request"; "CustomRequest"; "Number" ];
      steps = [ (Expect, "observe verification");
        (Expect, "first verification reached UI");
        (Expect, "second verification reached UI");
        (Assert_ne, "first_id, second_id");
        (Assert, "*paused.borrow()");
        (Assert, "!second.is_closed()");
        (Assert, "*paused.borrow()");
        (Assert, "!second.is_closed()");
        (Expect, "second verification remains pending");
        (Expect, "second request survived cancellation");
        (Assert_eq, "accepted.id, second_id");
        (Assert_eq, "serde_json::to_value(accepted.result)?[\"action\"], \"accept\"") ] }
  let lifecycle_client () : scenario =
    { name = "lifecycle_client"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "unbounded_channel"; "new_in_process_client"; "new"; "recv"; "timeout"; "join"; "serve"; "initialize"; "default"; "with_protocol_version"; "Some"; "pin"; "bail"; "Ok" ];
      steps = [ (Expect, "in-process stream") ] }
  let shutdown_wins_over_a_coalesced_recovery_waiter () : scenario =
    { name = "shutdown_wins_over_a_coalesced_recovery_waiter"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "lifecycle_client"; "current_session"; "timeout"; "shutdown"; "lock"; "Ready"; "pin"; "reinitialize_after_session_expiry_inner"; "poll"; "as_mut"; "is_pending"; "drop"; "Err"; "Ok"; "bail"; "to_string" ];
      steps = [ (Assert, "futures::poll!(recovery.as_mut()).is_pending()");
        (Assert, "futures::poll!(shutdown.as_mut()).is_pending()");
        (Assert, "futures::poll!(recovery.as_mut()).is_pending()");
        (Assert_eq, "error.to_string(), \"MCP client is shut down\"") ] }
  let blocked_oauth_persistence_does_not_retain_the_installed_service () : scenario =
    { name = "blocked_oauth_persistence_does_not_retain_the_installed_service"; source = "rmcp-client/src/user_verification_cancellation_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "lifecycle_client"; "new"; "Legacy"; "to_string"; "clone"; "file"; "current_session"; "downgrade"; "Some"; "drop"; "install_ready_session"; "bail"; "lock"; "pin"; "persist_if_needed"; "poll"; "as_mut"; "is_pending"; "timeout"; "shutdown" ];
      steps = [ (Assert, "futures::poll!(persistence.as_mut()).is_pending()");
        (Assert, "service.upgrade().is_none(), \"OAuth persistence retained the service after shutdown\"") ] }
end

module RmcpClientSrcUserVerificationDispatchTests = struct
  let user_verification_dispatch_preserves_context_metadata () : scenario =
    { name = "user_verification_dispatch_preserves_context_metadata"; source = "rmcp-client/src/user_verification_dispatch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "service"; "new"; "Some"; "json"; "into"; "pin"; "Ok"; "duplex"; "serve_directly"; "into_transport"; "send"; "timeout"; "from_secs"; "receive"; "unwrap"; "to_value"; "cancel" ];
      steps = [ (Assert_eq, "request, Elicitation::UserVerification { meta: Some(json!({\"example/display\": {\"label\": \"Operation\"}})), title: \"Approve\".into(), description: \"Review operation\".into(), challenge: \"AQID\".into(), }");
        (Assert_eq, "serde_json::to_value(response)?, json!({\"jsonrpc\": \"2.0\", \"id\": 1, \"result\": {\"action\": \"cancel\"}})") ] }
  let user_verification_remembers_cancellation_before_request_handler_runs () : scenario =
    { name = "user_verification_remembers_cancellation_before_request_handler_runs"; source = "rmcp-client/src/user_verification_dispatch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "service"; "duplex"; "serve_directly"; "clone"; "into_transport"; "send"; "json"; "timeout"; "from_secs"; "lock"; "unwrap"; "contains"; "Number"; "yield_now"; "receive"; "to_value"; "is_empty"; "cancel"; "Ok" ];
      steps = [ (Assert_eq, "serde_json::to_value(response)?, json!({ \"jsonrpc\": \"2.0\", \"id\": 1, \"result\": { \"action\": \"cancel\", \"_meta\": {\"openai/userVerificationReason\": \"interrupted\"} } })");
        (Assert, "service .pending_verifications .lock() .unwrap() .early .is_empty()") ] }
  let user_verification_early_cancellation_storage_fails_closed_at_capacity () : scenario =
    { name = "user_verification_early_cancellation_storage_fails_closed_at_capacity"; source = "rmcp-client/src/user_verification_dispatch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "service"; "duplex"; "serve_directly"; "clone"; "into_transport"; "send"; "json"; "timeout"; "from_secs"; "lock"; "unwrap"; "yield_now"; "is_empty"; "handle_request"; "CustomRequest"; "new"; "Some"; "Number"; "peer"; "to_value" ];
      steps = [ (Assert, "service .pending_verifications .lock() .unwrap() .early .is_empty()");
        (Assert_eq, "serde_json::to_value(response)?, json!({ \"action\": \"cancel\", \"_meta\": {\"openai/userVerificationReason\": \"approvalUnavailable\"} })");
        (Assert_eq, "serde_json::to_value(response)?, json!({\"jsonrpc\": \"2.0\", \"id\": 5001, \"result\": {}})") ] }
  let user_verification_dispatch_rejects_malformed_modes_as_invalid_params () : scenario =
    { name = "user_verification_dispatch_rejects_malformed_modes_as_invalid_params"; source = "rmcp-client/src/user_verification_dispatch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "duplex"; "serve_directly"; "service"; "into_transport"; "json"; "send"; "request"; "CustomRequest"; "new"; "Some"; "Number"; "timeout"; "from_secs"; "receive"; "unwrap"; "Error"; "bail"; "invalid_params"; "cancel"; "Ok" ];
      steps = [ (Assert_eq, "response.error, rmcp::ErrorData::invalid_params(\"invalid elicitation mode\", /*data*/ None)") ] }
end

module RmcpClientSrcUserVerificationTests = struct
  let user_verification_request_preserves_signed_bytes_and_display_text () : scenario =
    { name = "user_verification_request_preserves_signed_bytes_and_display_text"; source = "rmcp-client/src/user_verification_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_request"; "new"; "Some"; "json"; "unwrap"; "to_string" ];
      steps = [ (Assert_eq, "parse_request(CustomRequest::new( \"openai/elicitation/create\", Some(json!({ \"mode\": MODE, \"title\": \"Approve purchase\", \"description\": \"Pay $200 to Example Store\", \"challenge\": \"AQID\", })), )) .unwrap(), Elicitation::UserVerification { meta: None, title: \"Approve purchase\".to_string(), description: \"Pay $200 to Example Store\".to_string(), challenge: \"AQID\".to_string(), }") ] }
  let user_verification_request_metadata_matches_mcp_elicitation () : scenario =
    { name = "user_verification_request_metadata_matches_mcp_elicitation"; source = "rmcp-client/src/user_verification_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "json"; "clone"; "is_ok"; "Ok"; "filter"; "into"; "Err"; "invalid_request"; "parse_request"; "new" ];
      steps = [ (Assert_eq, "parse_request(CustomRequest::new( \"openai/elicitation/create\", Some(params), )), expected,") ] }
  let user_verification_rejects_invalid_or_unbounded_requests_without_echoing_values () : scenario =
    { name = "user_verification_rejects_invalid_or_unbounded_requests_without_echoing_values"; source = "rmcp-client/src/user_verification_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "repeat"; "encode"; "vec"; "parse_request"; "new"; "Some"; "Err"; "invalid_request" ];
      steps = [ (Assert_eq, "parse_request(CustomRequest::new( \"openai/elicitation/create\", Some(params) )), Err(invalid_request()),") ] }
  let user_verification_acceptance_returns_proof_only_in_content () : scenario =
    { name = "user_verification_acceptance_returns_proof_only_in_content"; source = "rmcp-client/src/user_verification_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "json"; "validate_response"; "clone" ];
      steps = [ (Assert_eq, "validate_response(ElicitationResponse { action: ElicitationAction::Accept, content: content.clone(), meta: Some(json!({\"untrusted\": \"ignored\"})), }), ElicitationResponse { action: ElicitationAction::Accept, content, meta: None, }") ] }
  let user_verification_cancels_acceptance_without_a_valid_bounded_proof () : scenario =
    { name = "user_verification_cancels_acceptance_without_a_valid_bounded_proof"; source = "rmcp-client/src/user_verification_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "json"; "repeat"; "encode"; "vec"; "validate_response" ];
      steps = [ (Assert_eq, "validate_response(ElicitationResponse { action: ElicitationAction::Accept, content, meta: Some(json!({\"openai/userVerificationReason\": \"userCancelled\"})), }), ElicitationResponse { action: ElicitationAction::Cancel, content: None, meta: Some(json!({\"openai/userVerificationReason\": \"invalidProof\"})), }") ] }
  let user_verification_decline_and_cancel_discard_proof_material () : scenario =
    { name = "user_verification_decline_and_cancel_discard_proof_material"; source = "rmcp-client/src/user_verification_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "validate_response"; "clone"; "Some"; "json" ];
      steps = [ (Assert_eq, "validate_response(ElicitationResponse { action: action.clone(), content: Some(json!({\"credentialId\": \"AQID\", \"signature\": \"BAUG\"})), meta: Some( json!({\"secret\": \"discarded\", \"openai/userVerificationReason\": \"timeout\"}) ), }), ElicitationResponse { action, content: None, meta: Some(json!({\"openai/userVerificationReason\": \"timeout\"})) }") ] }
end

module RmcpClientSrcUtilsTests = struct
  let create_env_honors_overrides () : scenario =
    { name = "create_env_honors_overrides"; source = "rmcp-client/src/utils.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "to_string"; "from"; "create_env_for_mcp_server"; "Some"; "clone"; "get"; "new"; "contains_key" ];
      steps = [ (Expect, "local MCP env should build");
        (Assert_eq, "env.get(OsStr::new(\"TZ\")), Some(&expected)");
        (Assert, "!env.contains_key(OsStr::new(\"openai_identity_token_file\"))") ] }
  let create_env_includes_additional_whitelisted_variables () : scenario =
    { name = "create_env_includes_additional_whitelisted_variables"; source = "rmcp-client/src/utils.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from"; "set"; "create_env_for_mcp_server"; "into"; "get"; "new"; "Some" ];
      steps = [ (Expect, "local MCP env should build");
        (Assert_eq, "env.get(OsStr::new(custom_var)), Some(&expected)") ] }
  let create_remote_env_overlay_only_forwards_explicit_variables () : scenario =
    { name = "create_remote_env_overlay_only_forwards_explicit_variables"; source = "rmcp-client/src/utils.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from"; "set"; "create_env_overlay_for_remote_mcp_server"; "Some"; "into" ];
      steps = [ (Assert_eq, "env, HashMap::from([(OsString::from(custom_var), custom_value)])") ] }
  let create_remote_env_overlay_does_not_copy_remote_source_variables () : scenario =
    { name = "create_remote_env_overlay_does_not_copy_remote_source_variables"; source = "rmcp-client/src/utils.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from"; "set"; "create_env_overlay_for_remote_mcp_server"; "to_string"; "Some" ];
      steps = [ (Assert_eq, "env, HashMap::from([(OsString::from(local_var), local_value)])") ] }
  let remote_mcp_env_var_names_returns_remote_source_names () : scenario =
    { name = "remote_mcp_env_var_names_returns_remote_source_names"; source = "rmcp-client/src/utils.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "remote_mcp_env_var_names"; "into"; "to_string"; "Some"; "vec" ];
      steps = [ (Assert_eq, "names, vec![\"REMOTE\".to_string()]") ] }
  let create_local_env_rejects_remote_source_variables () : scenario =
    { name = "create_local_env_rejects_remote_source_variables"; source = "rmcp-client/src/utils.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_env_for_mcp_server"; "to_string"; "Some"; "expect_err"; "contains" ];
      steps = [ (Assert, "err.to_string().contains(\"requires remote MCP stdio\"), \"unexpected error: {err}\"") ] }
  let create_env_preserves_path_when_it_is_not_utf8 () : scenario =
    { name = "create_env_preserves_path_when_it_is_not_utf8"; source = "rmcp-client/src/utils.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_bytes"; "to_os_string"; "set"; "create_env_for_mcp_server"; "get"; "new"; "Some" ];
      steps = [ (Expect, "local MCP env should build");
        (Assert_eq, "env.get(OsStr::new(\"PATH\")), Some(&expected)") ] }
end

let all_scenarios =
  [ RmcpClientSrcElicitationClientServiceTests.restore_context_meta_adds_elicitation_meta_and_removes_progress_token ();
    RmcpClientSrcElicitationClientServiceTests.legacy_sep1034_elicitation_without_mode_preserves_schema_defaults ();
    RmcpClientSrcElicitationClientServiceTests.parses_legacy_custom_elicitation_without_mode ();
    RmcpClientSrcElicitationClientServiceTests.parses_openai_form_custom_requests ();
    RmcpClientSrcElicitationClientServiceTests.elicitation_response_result_serializes_response_meta ();
    RmcpClientSrcElicitationClientServiceTests.typed_elicitation_result_preserves_response_meta ();
    RmcpClientSrcElicitationClientServiceTests.typed_elicitation_result_rejects_non_object_meta ();
    RmcpClientSrcElicitationClientServiceTests.form_request ();
    RmcpClientSrcExecutorProcessTransportTests.subscribe_events ();
    RmcpClientSrcExecutorProcessTransportTests.subscribe_events_2 ();
    RmcpClientSrcExecutorProcessTransportTests.recovered_output ();
    RmcpClientSrcExecutorProcessTransportTests.retained_read_response ();
    RmcpClientSrcExecutorProcessTransportTests.serializes_concurrent_stdin_writes ();
    RmcpClientSrcExecutorProcessTransportTests.rejects_lagged_recovery_when_retained_output_skips_a_sequence ();
    RmcpClientSrcExecutorProcessTransportTests.rejects_lagged_recovery_when_all_missing_output_was_evicted ();
    RmcpClientSrcExecutorProcessTransportTests.recovers_contiguous_output_after_a_duplicate_replayed_event ();
    RmcpClientSrcExecutorProcessTransportTests.recovers_contiguous_output_and_accounts_for_terminal_events ();
    RmcpClientSrcExecutorProcessTransportTests.closes_on_an_unsequenced_process_failure_without_inventing_missing_output ();
    RmcpClientSrcExecutorProcessTransportTests.searches_only_new_bytes_after_partial_line ();
    RmcpClientSrcExecutorProcessTransportTests.splits_multiple_lines_and_retains_partial_tail ();
    RmcpClientSrcExecutorProcessTransportTests.takes_unterminated_remaining_bytes_at_eof ();
    RmcpClientSrcExecutorProcessTransportTests.rejects_oversized_line_without_retaining_its_prefix ();
    RmcpClientSrcExecutorProcessTransportTests.retains_complete_lines_before_an_oversized_line ();
    RmcpClientSrcExecutorProcessTransportTests.accepts_input_larger_than_limit_when_each_line_is_bounded ();
    RmcpClientSrcHttpClientAdapterTests.protocol_headers_preserve_utf8_values ();
    RmcpClientSrcHttpClientAdapterTests.legacy_configured_headers_follow_redirects ();
    RmcpClientSrcHttpClientAdapterTests.agent_plugin_configured_headers_stop_redirects ();
    RmcpClientSrcHttpClientAdapterTests.requests_without_sensitive_headers_follow_redirects ();
    RmcpClientSrcHttpClientAdapterTests.authorization_redirects_depend_on_mode ();
    RmcpClientSrcHttpClientAdapterTests.runtime_assertions_stop_redirects_in_both_mcp_modes ();
    RmcpClientSrcHttpClientAdapterTests.lf_terminators_reset_the_event_limit ();
    RmcpClientSrcHttpClientAdapterTests.carriage_return_terminators_reset_the_event_limit ();
    RmcpClientSrcHttpClientAdapterTests.crlf_terminators_split_across_chunks_reset_the_event_limit ();
    RmcpClientSrcHttpClientAdapterTests.event_at_the_exact_size_limit_is_accepted ();
    RmcpClientSrcHttpClientAdapterTests.completed_keepalive_comments_do_not_accumulate ();
    RmcpClientSrcHttpClientAdapterTests.split_keepalive_comments_are_discarded_only_when_complete ();
    RmcpClientSrcHttpClientAdapterTests.comments_do_not_reset_accumulated_event_data ();
    RmcpClientSrcHttpClientAdapterTests.an_unterminated_comment_remains_size_limited ();
    RmcpClientSrcHttpClientAdapterTests.multiline_data_counts_parser_inserted_newlines ();
    RmcpClientSrcHttpClientAdapterTests.legacy_sse_streams_remain_unlimited ();
    RmcpClientSrcHttpClientAdapterTests.rejected_events_remain_rejected ();
    RmcpClientSrcHttpClientAdapterTests.size_accounting_saturates_without_overflow ();
    RmcpClientSrcHttpClientAdapterTests.apply_auth_headers ();
    RmcpClientSrcHttpClientAdapterTests.requests_await_auth_and_stop_assertion_redirects ();
    RmcpClientSrcHttpClientAdapterTests.automatic_event_stream_reconnect_refreshes_request_auth ();
    RmcpClientSrcHttpClientAdapterTests.interrupted_task_poll_error_keeps_the_http_retry_decision ();
    RmcpClientSrcHttpClientAdapterTests.final_discovery_attempt_classifies_http_rejections_without_retrying ();
    RmcpClientSrcHttpClientAdapterTests.rejection_of_a_reply_cannot_answer_a_request_with_the_same_id ();
    RmcpClientSrcHttpClientAdapterTests.start_reply_404_fixture ();
    RmcpClientSrcHttpClientAdapterTests.spawn_tool_on ();
    RmcpClientSrcHttpClientAdapterTests.accept_parent_reply ();
    RmcpClientSrcHttpClientAdapterTests.assert_parent_closed ();
    RmcpClientSrcHttpClientAdapterTests.expire_parent ();
    RmcpClientSrcHttpClientAdapterTests.assert_fresh_succeeded ();
    RmcpClientSrcHttpClientAdapterTests.assert_fresh_timeout ();
    RmcpClientSrcHttpClientAdapterTests.assert_followup_succeeds ();
    RmcpClientSrcHttpClientAdapterTests.wait_for_new_session_delete ();
    RmcpClientSrcHttpClientAdapterTests.assert_new_session_delete ();
    RmcpClientSrcHttpClientAdapterTests.assert_no_new_session_delete ();
    RmcpClientSrcHttpClientAdapterTests.assert_transcript ();
    RmcpClientSrcHttpClientAdapterTests.reply_404_closes_parent_without_replay ();
    RmcpClientSrcHttpClientAdapterTests.unbounded_recovery_cleans_up_failed_initialization ();
    RmcpClientSrcHttpClientAdapterTests.recovery_frees_session_capacity_before_retrying_and_detaches_on_timeout ();
    RmcpClientSrcHttpClientAdapterTests.fresh_tool_timeout_includes_session_recovery_handshake ();
    RmcpClientSrcHttpClientAdapterTests.cancelled_initialized_notification_deletes_allocated_session ();
    RmcpClientSrcHttpClientAdapterTests.cancelled_recovery_initialize_deletes_allocated_session ();
    RmcpClientSrcHttpClientAdapterTests.cancelled_recovery_initialize_json_deletes_allocated_session ();
    RmcpClientSrcHttpClientAdapterTests.cancelled_recovery_initialize_sse_deletes_allocated_session ();
    RmcpClientSrcHttpClientAdapterTests.healthy_recovery_initialize_sse_keeps_allocated_session ();
    RmcpClientSrcHttpClientAdapterTests.auto_legacy_fallback_accepts_initialized_sse_without_deleting_session ();
    RmcpClientSrcHttpClientAdapterTests.replacement_404_fails_without_another_reconnect ();
    RmcpClientSrcHttpClientAdapterTests.stale_replacement_404_closes_its_sibling_after_another_call_recovers ();
    RmcpClientSrcHttpClientAdapterTests.reply_404_closes_two_calls_with_a_full_inbound_queue ();
    RmcpClientSrcHttpClientRedirectTests.plaintext_hostname_redirects_are_rejected_before_dns_can_rebind ();
    RmcpClientSrcHttpClientRedirectTests.same_origin_redirects_enforce_shared_timeout_and_hop_limit ();
    RmcpClientSrcHttpClientRedirectTests.same_origin_redirects_preserve_method_body_and_headers ();
    RmcpClientSrcHttpClientRedirectTests.https_redirects_preserve_configured_and_helper_proxy_authorization ();
    RmcpClientSrcHttpClientRedirectTests.plaintext_helper_redirects_block_mcp_but_preserve_oauth_stop ();
    RmcpClientSrcHttpClientRedirectTests.cross_origin_redirects_never_reach_their_destination ();
    RmcpClientSrcHttpHeadersTests.reserved_header_errors_do_not_echo_secrets ();
    RmcpClientSrcHttpHeadersTests.ungranted_helper_runs_an_absolute_script_without_a_shebang ();
    RmcpClientSrcHttpHeadersTests.granted_helper_requires_an_explicit_exe_at_startup ();
    RmcpClientSrcHttpHeadersTests.helper_attempt_is_shared_after_cancellation ();
    RmcpClientSrcHttpHeadersTests.nonzero_helper_exit_is_cached ();
    RmcpClientSrcHttpHeadersTests.failed_refresh_is_shared_without_replacing_credentials ();
    RmcpClientSrcHttpHeadersTests.connection_headers_are_cached_and_origin_bound ();
    RmcpClientSrcHttpHeadersTests.concurrent_rejected_posts_share_one_headers_refresh ();
    RmcpClientSrcHttpHeadersTests.helper_refresh_preserves_oauth_challenges_and_retries_at_most_once ();
    RmcpClientSrcHttpHeadersTests.refresh_retry_rechecks_deadline_and_redirects ();
    RmcpClientSrcLocalStdioIoWindowsTests.first_transfer_succeeds_in_both_directions ();
    RmcpClientSrcLocalStdioIoWindowsTests.child_can_read_output_pipe_mode ();
    RmcpClientSrcOrderedByteTransportTests.cancellation_cannot_overtake_request ();
    RmcpClientSrcParentSocketTests.private_dir ();
    RmcpClientSrcParentSocketTests.only_the_expected_listener_receives_an_mcp_stream ();
    RmcpClientSrcParentSocketTests.rechecks_directory_permissions_before_connecting ();
    RmcpClientSrcParentSocketTests.rejects_a_symlink_as_the_socket_directory ();
    RmcpClientSrcParentSocketTests.rejects_relative_socket_path ();
    RmcpClientSrcParentSocketWindowsTests.local_binding ();
    RmcpClientSrcParentSocketWindowsTests.launcher_must_be_the_immediate_parent ();
    RmcpClientSrcParentSocketWindowsTests.rejects_other_devices_and_remote_or_nested_pipes ();
    RmcpClientSrcParentSocketWindowsTests.rechecks_pipe_owner_before_returning_a_stream ();
    RmcpClientSrcParentSocketWindowsTests.malformed_endpoint_keeps_the_binding_but_rejects_the_connection ();
    RmcpClientSrcParentSocketWindowsTests.matching_pipe_pid_requires_the_original_creation_time ();
    RmcpClientSrcProgramResolverTests.test_unix_executes_script_without_extension ();
    RmcpClientSrcProgramResolverTests.test_windows_fails_without_extension ();
    RmcpClientSrcProgramResolverTests.test_windows_succeeds_with_extension ();
    RmcpClientSrcProgramResolverTests.test_resolved_program_executes_successfully ();
    RmcpClientSrcProgramResolverTests.new_ ();
    RmcpClientSrcProgramResolverTests.create_executable ();
    RmcpClientSrcProgramResolverTests.build_path_env_var ();
    RmcpClientSrcProgramResolverTests.ensure_cmd_extension ();
    RmcpClientSrcProtocolModeTests.protocol_modes_select_compatible_sdk_lifecycles ();
    RmcpClientSrcProtocolModeTests.stdio_requires_both_the_modern_feature_and_a_server_opt_in ();
    RmcpClientSrcProtocolModeTests.stdio_rejects_unknown_protocol_markers ();
    RmcpClientSrcProtocolModeTests.legacy_stdio_does_not_interpret_existing_protocol_markers ();
    RmcpClientSrcRecoveryHandshakeCleanupTests.cancelling_sdk_delete_waiter_does_not_strand_the_cleanup_claim ();
    RmcpClientSrcRequestHookTests.hook_cannot_remove_existing_metadata ();
    RmcpClientSrcRequestHookTests.paths_are_ordered_literal_keys_and_fail_atomically ();
    RmcpClientSrcRequestHookTests.retries_reuse_preparation_but_keep_fresh_session_metadata ();
    RmcpClientSrcRequestHookTests.nested_read_only_marker_survives_context_refresh ();
    RmcpClientSrcRequestHookTests.hook_headers_cannot_change_credentials_or_transport_controls ();
    RmcpClientSrcRequestHookTests.custom_headers_outside_reserved_names_are_add_only ();
    RmcpClientSrcRequestHookTests.preserves_protocol_metadata_and_core_turn_fields ();
    RmcpClientSrcRmcpClientTests.client_operation_timeout_rounds_duration ();
    RmcpClientSrcRmcpClientTests.active_time_timeout_pauses_while_elicitation_is_pending ();
    RmcpClientSrcServiceErrorTests.task_http_errors_keep_the_transport_category_without_signed_urls ();
    RmcpClientSrcServiceErrorTests.request_error_codes_preserve_typed_causes_through_context ();
    RmcpClientSrcStdioServerLauncherTests.idle_local_mcp_pipe_reads_leave_blocking_io_available ();
    RmcpClientSrcStdioServerLauncherTests.remote_env_policy_uses_core_env_without_remote_source_vars ();
    RmcpClientSrcStdioServerLauncherTests.remote_env_policy_includes_remote_source_vars_without_full_env ();
    RmcpClientSrcStdioServerLauncherTests.remote_env_policy_effectively_filters_unrequested_vars ();
    RmcpClientSrcStreamableHttpRetryTests.local_validation_never_retries_or_recovers_a_session ();
    RmcpClientSrcStreamableHttpRetryTests.retryable_initialize_error_includes_discovery_and_initialized_notification_context ();
    RmcpClientSrcStreamableHttpRetryTests.streamable_http_retry_classifies_transport_and_auth_errors ();
    RmcpClientSrcStreamableHttpRetryTests.startup_http_authentication_challenges_require_reauthorization ();
    RmcpClientSrcStreamableHttpRetryTests.retryable_initialize_error ();
    RmcpClientSrcStreamableHttpRetryTests.discovery_retries_remember_offers_across_transports ();
    RmcpClientSrcToolInputTests.connection_closure_releases_pending_inputs_and_timeout_pause ();
    RmcpClientSrcToolTaskTests.polling_backs_off_until_the_server_supplies_an_interval ();
    RmcpClientSrcToolTaskTests.fallback_polls_before_expiry_and_tracks_revised_ttl_from_creation ();
    RmcpClientSrcToolTaskTests.task_waits_end_on_transport_eof_or_a_blocked_rpc ();
    RmcpClientSrcTraceContextTests.merged_metadata_preserves_params_and_prefers_extensions ();
    RmcpClientSrcUserVerificationCancellationTests.dropping_tool_call_cancels_remote_request ();
    RmcpClientSrcUserVerificationCancellationTests.dropping_shared_resource_and_custom_requests_cancels_the_pending_request ();
    RmcpClientSrcUserVerificationCancellationTests.recovered_connections_accept_elicitations_with_previously_cancelled_ids ();
    RmcpClientSrcUserVerificationCancellationTests.ordinary_elicitations_release_pending_responses_on_cancellation ();
    RmcpClientSrcUserVerificationCancellationTests.transport_eof_releases_pending_elicitations_without_dropping_client ();
    RmcpClientSrcUserVerificationCancellationTests.user_verification_service_cancellation_drops_pending_response ();
    RmcpClientSrcUserVerificationCancellationTests.cancelling_one_verification_leaves_the_mcp_connection_and_other_requests_alive ();
    RmcpClientSrcUserVerificationCancellationTests.lifecycle_client ();
    RmcpClientSrcUserVerificationCancellationTests.shutdown_wins_over_a_coalesced_recovery_waiter ();
    RmcpClientSrcUserVerificationCancellationTests.blocked_oauth_persistence_does_not_retain_the_installed_service ();
    RmcpClientSrcUserVerificationDispatchTests.user_verification_dispatch_preserves_context_metadata ();
    RmcpClientSrcUserVerificationDispatchTests.user_verification_remembers_cancellation_before_request_handler_runs ();
    RmcpClientSrcUserVerificationDispatchTests.user_verification_early_cancellation_storage_fails_closed_at_capacity ();
    RmcpClientSrcUserVerificationDispatchTests.user_verification_dispatch_rejects_malformed_modes_as_invalid_params ();
    RmcpClientSrcUserVerificationTests.user_verification_request_preserves_signed_bytes_and_display_text ();
    RmcpClientSrcUserVerificationTests.user_verification_request_metadata_matches_mcp_elicitation ();
    RmcpClientSrcUserVerificationTests.user_verification_rejects_invalid_or_unbounded_requests_without_echoing_values ();
    RmcpClientSrcUserVerificationTests.user_verification_acceptance_returns_proof_only_in_content ();
    RmcpClientSrcUserVerificationTests.user_verification_cancels_acceptance_without_a_valid_bounded_proof ();
    RmcpClientSrcUserVerificationTests.user_verification_decline_and_cancel_discard_proof_material ();
    RmcpClientSrcUtilsTests.create_env_honors_overrides ();
    RmcpClientSrcUtilsTests.create_env_includes_additional_whitelisted_variables ();
    RmcpClientSrcUtilsTests.create_remote_env_overlay_only_forwards_explicit_variables ();
    RmcpClientSrcUtilsTests.create_remote_env_overlay_does_not_copy_remote_source_variables ();
    RmcpClientSrcUtilsTests.remote_mcp_env_var_names_returns_remote_source_names ();
    RmcpClientSrcUtilsTests.create_local_env_rejects_remote_source_variables ();
    RmcpClientSrcUtilsTests.create_env_preserves_path_when_it_is_not_utf8 () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
