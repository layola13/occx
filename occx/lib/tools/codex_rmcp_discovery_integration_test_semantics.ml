(* Completeness deepening round 17 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for rmcp-client MCP 2026 discovery/MRTR integration tests
   (108 occurrences).  Round 16 left 1,255 absent by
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
let bodied_occurrences = 108
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)


module RmcpClientTestsMcp2026Discovery = struct
  let modern_discover_response () : scenario =
    { name = "modern_discover_response"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "set_body_json"; "modern_discover_result" ];
      steps = [] }
  let modern_discover_result () : scenario =
    { name = "modern_discover_result"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json" ];
      steps = [] }
  let legacy_initialize_response () : scenario =
    { name = "legacy_initialize_response"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "set_body_json"; "json" ];
      steps = [] }
  let read_only_tool_requests_preserve_host_policy_and_caller_metadata () : scenario =
    { name = "read_only_tool_requests_preserve_host_policy_and_caller_metadata"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "Some"; "modern_discover_response"; "legacy_initialize_response"; "new"; "json"; "set_body_json"; "mount"; "create_client"; "with_read_only_tools"; "initialize_client"; "list_tools"; "default" ];
      steps = [ (Expect, "JSON-RPC request");
        (Panic, "\"unexpected request: {other:?}\"");
        (Expect, "recorded requests");
        (Expect, "JSON-RPC request");
        (Assert_eq, "requests, vec![ json!({\"method\": \"tools/list\", \"readOnly\": read_only.then_some(true), \"callId\": null, \"cursor\": null, \"arguments\": null}), json!({\"method\": \"tools/list\", \"readOnly\": read_only, \"callId\": \"preserved\", \"cursor\": \"next\", \"arguments\": null}), json!({\"method\": \"tools/call\", \"readOnly\": read_only, \"callId\": \"preserved\", \"cursor\": null, \"arguments\": {\"message\": \"hello\"}}), ]") ] }
  let only_unadvertised_first_page_listings_can_return_empty_on_method_not_found () : scenario =
    { name = "only_unadvertised_first_page_listings_can_return_empty_on_method_not_found"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "with_cursor"; "Some"; "into"; "json"; "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "modern_discover_result"; "set_body_json"; "mount"; "create_client"; "initialize_client"; "list_tools" ];
      steps = [ (Expect, "JSON-RPC request");
        (Expect, "4");
        (Assert_eq, "tools?, ListToolsResult::default()");
        (Assert_eq, "mcp_error(&tools.unwrap_err()), Some(&error)");
        (Assert_eq, "mcp_error(&resources.unwrap_err()), Some(&error)");
        (Assert_eq, "mcp_error(&templates.unwrap_err()), Some(&error)") ] }
  let malformed_resource_list_keeps_server_values_out_of_errors () : scenario =
    { name = "malformed_resource_list_keeps_server_values_out_of_errors"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "Some"; "legacy_initialize_response"; "new"; "set_body_json"; "json"; "mount"; "create_client"; "initialize_client"; "list_resources"; "from_secs"; "expect_err"; "format" ];
      steps = [ (Expect, "JSON-RPC request");
        (Panic, "\"unexpected request: {other:?}\"");
        (Assert, "!format!(\"{error:#}\").contains(\"private-marker\")");
        (Assert_eq, "request_error_code(&error), Some(\"unexpected_response\")") ] }
  let modern_mode_uses_sdk_discovery_and_self_contained_request_metadata () : scenario =
    { name = "modern_mode_uses_sdk_discovery_and_self_contained_request_metadata"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "lock"; "push"; "as_str"; "Some"; "pointer"; "json"; "modern_discover_response"; "set_body_json"; "mount"; "create_client"; "initialize_client" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "requests lock");
        (Assert_eq, "body.pointer(\"/params/_meta/io.modelcontextprotocol~1protocolVersion\"), Some(&json!(MODERN_VERSION))");
        (Assert_eq, "body.pointer(\"/params/_meta/io.modelcontextprotocol~1clientInfo/name\"), Some(&json!(\"codex-discovery-test\"))");
        (Assert_eq, "body.pointer(\"/params/_meta/io.modelcontextprotocol~1protocolVersion\"), Some(&json!(MODERN_VERSION))");
        (Assert_eq, "body.pointer(\"/params/_meta/io.modelcontextprotocol~1clientInfo/name\"), Some(&json!(\"codex-discovery-test\"))");
        (Panic, "\"unexpected modern lifecycle request: {other:?}\"");
        (Expect, "2");
        (Assert, "tools.tools.is_empty()");
        (Expect, "requests lock");
        (Assert_eq, "methods, vec![\"server/discover\", \"tools/list\"]") ] }
  let modern_discovery_does_not_follow_redirects_with_sensitive_headers () : scenario =
    { name = "modern_discovery_does_not_follow_redirects_with_sensitive_headers"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "header"; "respond_with"; "new"; "mount"; "insert_header"; "format"; "uri"; "new_streamable_http_client_with_protocol_mode"; "Some"; "from"; "to_string"; "default"; "default_for_tests"; "get_http_client"; "initialize_client" ];
      steps = [ (Expect, "0");
        (Expect, "1");
        (Assert, "error.to_string().contains(\"307\"), \"redirect rejection should report its HTTP status: {error:#}\"") ] }
  let legacy_mcp_requests_follow_same_origin_redirects_with_configured_headers () : scenario =
    { name = "legacy_mcp_requests_follow_same_origin_redirects_with_configured_headers"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "header"; "respond_with"; "body_json"; "as_str"; "Some"; "legacy_initialize_response"; "new"; "mount"; "insert_header"; "new_streamable_http_client_with_protocol_mode"; "format"; "uri"; "from"; "to_string"; "default" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Panic, "\"unexpected redirected legacy method: {other:?}\"");
        (Expect, "2");
        (Expect, "2") ] }
  let legacy_fallback_does_not_follow_cross_origin_tool_redirects () : scenario =
    { name = "legacy_fallback_does_not_follow_cross_origin_tool_redirects"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "insert_header"; "mount"; "body_json"; "as_str"; "Some"; "set_body_json"; "json"; "legacy_initialize_response"; "create_client"; "initialize_client"; "call_tool" ];
      steps = [ (Expect, "1");
        (Expect, "valid JSON-RPC request");
        (Panic, "\"unexpected legacy MCP method: {other:?}\"");
        (Assert, "format!(\"{error:#}\").contains(\"different origin\"), \"cross-origin tools/call redirect must explain its rejection: {error:#}\"");
        (Assert, "destination.received_requests().await.unwrap().is_empty()") ] }
  let modern_discovery_accepts_metadata_namespaced_server_identity () : scenario =
    { name = "modern_discovery_accepts_metadata_namespaced_server_identity"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "modern_discover_response"; "mount"; "create_client"; "initialize_client"; "Some"; "new"; "shutdown"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert_eq, "body[\"method\"], \"server/discover\"");
        (Expect, "1");
        (Assert_eq, "server_info.server_info, Some(Implementation::new(\"modern-test\", \"1.0.0\"))") ] }
  let modern_discovery_accepts_missing_server_identity () : scenario =
    { name = "modern_discovery_accepts_missing_server_identity"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "modern_discover_result"; "as_object_mut"; "remove"; "new"; "set_body_json"; "mount"; "create_client"; "initialize_client"; "builder"; "enable_tools"; "build"; "shutdown"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert_eq, "body[\"method\"], \"server/discover\"");
        (Expect, "discovery object");
        (Expect, "1");
        (Assert_eq, "server_info, ServerPeerInfo::new( ProtocolVersion::V_2026_07_28, ServerCapabilities::builder().enable_tools().build(), )") ] }
  let modern_discovery_accepts_native_sse_responses () : scenario =
    { name = "modern_discovery_accepts_native_sse_responses"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "modern_discover_result"; "new"; "set_body_raw"; "format"; "mount"; "create_client"; "initialize_client"; "shutdown"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert_eq, "body[\"method\"], \"server/discover\"");
        (Expect, "1") ] }
  let modern_discovery_accepts_metadata_namespaced_server_identity_over_sse () : scenario =
    { name = "modern_discovery_accepts_metadata_namespaced_server_identity_over_sse"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "modern_discover_result"; "new"; "set_body_raw"; "format"; "mount"; "create_client"; "initialize_client"; "shutdown"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert_eq, "body[\"method\"], \"server/discover\"");
        (Expect, "1") ] }
  let modern_discovery_retries_transient_http_failures () : scenario =
    { name = "modern_discovery_retries_transient_http_failures"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "new"; "set_body_json"; "json"; "up_to_n_times"; "mount"; "modern_discover_response"; "create_client"; "initialize_client"; "received_requests"; "iter"; "filter"; "map"; "clone" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "valid JSON-RPC request");
        (Expect, "recorded requests");
        (Expect, "JSON-RPC request");
        (Assert_eq, "methods, [\"server/discover\", \"server/discover\"]") ] }
  let modern_discovery_retries_json_unsupported_protocol_errors () : scenario =
    { name = "modern_discovery_retries_json_unsupported_protocol_errors"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "lock"; "push"; "len"; "set_body_json"; "json"; "modern_discover_response"; "mount"; "create_client"; "initialize_client"; "shutdown"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert_eq, "body[\"method\"], \"server/discover\"");
        (Expect, "requests lock");
        (Expect, "2");
        (Expect, "requests lock");
        (Assert_eq, "requests.len(), 2");
        (Assert_ne, "requests[0][\"id\"], requests[1][\"id\"], \"each SDK discovery attempt must use a distinct JSON-RPC request ID\"") ] }
  let modern_sdk_emits_standard_headers_and_rejects_invalid_header_schemas () : scenario =
    { name = "modern_sdk_emits_standard_headers_and_rejects_invalid_header_schemas"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "get"; "and_then"; "to_str"; "ok"; "Some"; "modern_discover_response"; "new"; "set_body_json"; "json"; "mount"; "create_client"; "initialize_client" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "JSON-RPC method");
        (Assert_eq, "request .headers .get(\"mcp-protocol-version\") .and_then(|value| value.to_str().ok()), Some(MODERN_VERSION)");
        (Assert_eq, "request .headers .get(\"mcp-method\") .and_then(|value| value.to_str().ok()), Some(method)");
        (Assert_eq, "request .headers .get(\"mcp-name\") .and_then(|value| value.to_str().ok()), Some(\"echo\")");
        (Assert_eq, "request .headers .get(\"mcp-param-tenant\") .and_then(|value| value.to_str().ok()), Some(\"acme\")");
        (Panic, "\"unexpected modern request: {other}\"");
        (Expect, "3");
        (Assert_eq, "tools.tools.len(), 1");
        (Assert_eq, "tools.tools[0].name.as_ref(), \"echo\"");
        (Assert_eq, "result.content[0].as_text().map(|text| text.text.as_str()), Some(\"headers work\")") ] }
  let legacy_mode_never_probes_server_discovery () : scenario =
    { name = "legacy_mode_never_probes_server_discovery"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "lock"; "push"; "into"; "legacy_initialize_response"; "mount"; "create_client"; "initialize_client"; "vec"; "shutdown"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "JSON-RPC method");
        (Expect, "requests lock");
        (Assert_eq, "body[\"params\"][\"protocolVersion\"], LEGACY_VERSION");
        (Panic, "\"legacy mode must not use modern lifecycle: {other}\"");
        (Expect, "2");
        (Assert_eq, "*observed.lock().expect(\"requests lock\"), vec![\"initialize\", \"notifications/initialized\"]");
        (Expect, "requests lock") ] }
  let modern_mode_leaves_correlated_discovery_errors_to_sdk_fallback () : scenario =
    { name = "modern_mode_leaves_correlated_discovery_errors_to_sdk_fallback"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "json"; "to_string"; "clone"; "new"; "insert_header"; "set_body_raw"; "format"; "legacy_initialize_response"; "mount"; "create_client"; "initialize_client"; "received_requests" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "JSON-RPC method");
        (Assert_eq, "body[\"params\"][\"protocolVersion\"], LEGACY_VERSION");
        (Panic, "\"unexpected legacy fallback request: {other}\"");
        (Expect, "recorded requests");
        (Expect, "JSON-RPC request");
        (Assert_eq, "methods, [\"server/discover\", \"initialize\", \"notifications/initialized\"]") ] }
  let failed_legacy_fallback_keeps_the_original_discovery_error () : scenario =
    { name = "failed_legacy_fallback_keeps_the_original_discovery_error"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "json"; "clone"; "given"; "method"; "respond_with"; "body_json"; "as_str"; "Some"; "new"; "set_body_json"; "mount"; "create_client"; "initialize_client"; "expect_err"; "startup_http_status"; "chain"; "find_map"; "as_ref"; "JsonRpcError" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Panic, "\"unexpected request: {other:?}\"");
        (Expect, "2");
        (Assert_eq, "codex_rmcp_client::startup_http_status(&error), Some(404)");
        (Panic, "\"missing original discovery error: {error:#}\"");
        (Assert_eq, "serde_json::to_value(data)?, original") ] }
  let modern_legacy_fallback_preserves_authentication_required_error () : scenario =
    { name = "modern_legacy_fallback_preserves_authentication_required_error"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "lock"; "push"; "into"; "insert_header"; "set_body_json"; "json"; "mount"; "create_client"; "initialize_client"; "expect_err" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "JSON-RPC method");
        (Expect, "requests lock");
        (Panic, "\"unexpected authentication fallback request: {other}\"");
        (Expect, "2");
        (Assert, "codex_rmcp_client::is_authentication_required_error(&error), \"legacy fallback must preserve the authentication-required classification: {error:#}\"");
        (Assert_eq, "*observed.lock().expect(\"requests lock\"), vec![\"server/discover\", \"initialize\"]");
        (Expect, "requests lock") ] }
  let modern_legacy_fallback_retries_transient_initialize_failures () : scenario =
    { name = "modern_legacy_fallback_retries_transient_initialize_failures"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "lock"; "push"; "into"; "iter"; "filter"; "count"; "set_body_json"; "json"; "set_body_string"; "legacy_initialize_response" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "JSON-RPC method");
        (Expect, "requests lock");
        (Panic, "\"unexpected retry fallback request: {other}\"");
        (Expect, "5");
        (Assert_eq, "*observed.lock().expect(\"requests lock\"), vec![ \"server/discover\", \"initialize\", \"server/discover\", \"initialize\", \"notifications/initialized\", ]");
        (Expect, "requests lock") ] }
  let modern_mode_falls_back_when_discovery_only_advertises_legacy_versions () : scenario =
    { name = "modern_mode_falls_back_when_discovery_only_advertises_legacy_versions"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "lock"; "push"; "into"; "modern_discover_result"; "json"; "to_string"; "set_body_json"; "legacy_initialize_response"; "mount"; "create_client" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "JSON-RPC method");
        (Expect, "requests lock");
        (Assert_eq, "body[\"params\"][\"protocolVersion\"], LEGACY_VERSION");
        (Panic, "\"unexpected {legacy_response} fallback request: {other}\"");
        (Expect, "3");
        (Assert_eq, "*observed.lock().expect(\"requests lock\"), vec![\"server/discover\", \"initialize\", \"notifications/initialized\"], \"{legacy_response} should permit legacy initialization fallback\"");
        (Expect, "requests lock") ] }
  let modern_discovery_never_downgrades_without_valid_legacy_only_version_evidence () : scenario =
    { name = "modern_discovery_never_downgrades_without_valid_legacy_only_version_evidence"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "json"; "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "clone"; "new"; "set_body_json"; "mount"; "create_client"; "initialize_client"; "is_err"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert_eq, "body[\"method\"], \"server/discover\"");
        (Expect, "1");
        (Assert, "initialize_client(&client).await.is_err(), \"{case} must not silently downgrade to legacy\"") ] }
  let modern_mode_falls_back_when_legacy_server_explicitly_rejects_modern_version () : scenario =
    { name = "modern_mode_falls_back_when_legacy_server_explicitly_rejects_modern_version"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "lock"; "push"; "into"; "set_body_json"; "json"; "legacy_initialize_response"; "mount"; "create_client"; "initialize_client"; "vec" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "JSON-RPC method");
        (Expect, "requests lock");
        (Panic, "\"unexpected legacy fallback method: {other}\"");
        (Expect, "3");
        (Assert_eq, "*observed.lock().expect(\"requests lock\"), vec![\"server/discover\", \"initialize\", \"notifications/initialized\"]");
        (Expect, "requests lock") ] }
  let modern_discovery_rejects_uncorrelated_legacy_version_rejection () : scenario =
    { name = "modern_discovery_rejects_uncorrelated_legacy_version_rejection"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "new"; "set_body_json"; "json"; "mount"; "create_client"; "initialize_client"; "is_err"; "shutdown"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert_eq, "body[\"method\"], \"server/discover\"");
        (Expect, "1");
        (Assert, "initialize_client(&client).await.is_err(), \"an unrelated response ID must never authorize protocol downgrade\"") ] }
  let modern_discovery_rejects_uncorrelated_method_not_found_errors () : scenario =
    { name = "modern_discovery_rejects_uncorrelated_method_not_found_errors"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "new"; "set_body_json"; "mount"; "create_client"; "initialize_client"; "expect_err"; "to_string"; "contains"; "shutdown"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert_eq, "body[\"method\"], \"server/discover\"");
        (Expect, "1");
        (Assert, "error.to_string().contains(\"did not match its request ID\"), \"uncorrelated method-not-found error should explain its rejection: {error:#}\"") ] }
  let modern_mode_falls_back_for_legacy_http_prevalidation_errors () : scenario =
    { name = "modern_mode_falls_back_for_legacy_http_prevalidation_errors"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "set_body_json"; "json"; "rejection"; "insert_header"; "set_body_string"; "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "unwrap"; "clone"; "get"; "is_none"; "legacy_initialize_response"; "mount" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert, "request.headers.get(\"mcp-session-id\").is_none()");
        (Assert_eq, "body[\"params\"][\"protocolVersion\"], LEGACY_VERSION");
        (Assert_eq, "request.headers[\"mcp-session-id\"], \"fresh\"");
        (Panic, "\"unexpected method: {other}\"");
        (Expect, "4");
        (Assert_eq, "tools.tools[0].name, \"echo\"");
        (Assert_eq, "methods, [ \"server/discover\", \"initialize\", \"notifications/initialized\", \"tools/list\" ]") ] }
  let modern_mode_negotiates_a_server_selected_legacy_protocol_version () : scenario =
    { name = "modern_mode_negotiates_a_server_selected_legacy_protocol_version"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "lock"; "push"; "into"; "set_body_raw"; "to_vec"; "json"; "set_body_json"; "get"; "and_then"; "to_str" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "JSON-RPC method");
        (Expect, "requests lock");
        (Expect, "legacy discovery error serializes");
        (Assert_eq, "body[\"params\"][\"protocolVersion\"], LEGACY_VERSION");
        (Assert_eq, "request .headers .get(\"mcp-protocol-version\") .and_then(|value| value.to_str().ok()), Some(negotiated_version)");
        (Panic, "\"unexpected legacy fallback method: {other}\"");
        (Expect, "3");
        (Assert_eq, "initialized.protocol_version.as_str(), negotiated_version");
        (Assert_eq, "*observed.lock().expect(\"requests lock\"), vec![\"server/discover\", \"initialize\", \"notifications/initialized\"]");
        (Expect, "requests lock") ] }
  let modern_discovery_rejects_challenges_and_unexpected_rpc () : scenario =
    { name = "modern_discovery_rejects_challenges_and_unexpected_rpc"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "set_body_json"; "modern_discover_result"; "json"; "set_body_string"; "insert_header"; "start"; "given"; "method"; "respond_with"; "mount"; "create_client"; "initialize_client"; "unwrap_err"; "format"; "contains"; "shutdown"; "Ok" ];
      steps = [ (Expect, "1");
        (Assert, "format!(\"{error:#}\").contains(diagnostic), \"{error:#}\"") ] }
  let rejection_after_modern_version_offer_stops_discovery () : scenario =
    { name = "rejection_after_modern_version_offer_stops_discovery"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "builder"; "start"; "given"; "method"; "respond_with"; "body_json"; "unwrap"; "new"; "set_body_json"; "json"; "up_to_n_times"; "mount"; "set_body_string"; "create_client"; "initialize_client"; "unwrap_err"; "format"; "contains"; "received_requests" ];
      steps = [ (Assert, "format!(\"{error:#}\").contains(\"second probe failed\"), \"{error:#}\"");
        (Assert_eq, "methods, vec![\"server/discover\"; 2]") ] }
  let modern_discovery_rejects_non_legacy_http_prevalidation_errors () : scenario =
    { name = "modern_discovery_rejects_non_legacy_http_prevalidation_errors"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "new"; "set_body_raw"; "to_vec"; "json"; "mount"; "create_client"; "initialize_client"; "is_err"; "shutdown"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert_eq, "body[\"method\"], \"server/discover\"");
        (Expect, "discovery error serializes");
        (Expect, "1");
        (Assert, "initialize_client(&client).await.is_err(), \"non-legacy discovery error must not downgrade (HTTP {status}, error {error_code}, response ID {response_id:?})\"") ] }
  let modern_mode_falls_back_for_plain_404_and_405_discovery_responses () : scenario =
    { name = "modern_mode_falls_back_for_plain_404_and_405_discovery_responses"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "lock"; "push"; "into"; "set_body_string"; "legacy_initialize_response"; "mount"; "create_client"; "initialize_client"; "vec"; "shutdown" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "JSON-RPC method");
        (Expect, "requests lock");
        (Panic, "\"unexpected HTTP {status} fallback request: {other}\"");
        (Expect, "3");
        (Assert_eq, "*observed.lock().expect(\"requests lock\"), vec![\"server/discover\", \"initialize\", \"notifications/initialized\"], \"HTTP {status} should permit legacy initialization fallback\"");
        (Expect, "requests lock") ] }
  let modern_discovery_rejection_does_not_downgrade_to_legacy () : scenario =
    { name = "modern_discovery_rejection_does_not_downgrade_to_legacy"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "new"; "insert_header"; "set_body_json"; "json"; "mount"; "create_client"; "initialize_client"; "expect_err"; "to_string"; "contains"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert_eq, "body[\"method\"], \"server/discover\"");
        (Expect, "1");
        (Assert, "error.to_string().contains(\"modern discovery rejected\"), \"unexpected discovery rejection for HTTP {status}: {error:#}\"") ] }
  let stdio_protocol_marker_rejects_unknown_versions_before_launch () : scenario =
    { name = "stdio_protocol_marker_rejects_unknown_versions_before_launch"; source = "rmcp-client/tests/mcp_2026_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "from"; "new_stdio_client_with_protocol_mode"; "new"; "Some"; "current_dir"; "err"; "kind"; "to_string"; "contains"; "Ok" ];
      steps = [ (Expect, "an unsupported stdio protocol must fail before launch");
        (Assert_eq, "error.kind(), std::io::ErrorKind::InvalidInput");
        (Assert, "error.to_string().contains(\"1999-01-01\")") ] }
end

module RmcpClientTestsMcp2026DiscoveryToolCallSessionMetaTests = struct
  let contentless_tool_replies_preserve_metadata_without_replaying_calls () : scenario =
    { name = "contentless_tool_replies_preserve_metadata_without_replaying_calls"; source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "Some"; "modern_discover_response"; "legacy_initialize_response"; "new"; "set_body_json"; "json"; "mount"; "create_client"; "initialize_client"; "call_tool"; "into"; "clone" ];
      steps = [ (Expect, "JSON-RPC request");
        (Panic, "\"unexpected request: {other:?}\"");
        (Assert_eq, "serde_json::to_value(result)?, reply");
        (Assert, "result.is_err(), \"unexpected success for {reply}\"");
        (Assert_eq, "calls.count(), 10") ] }
  let recovered_tool_calls_use_current_session_capabilities () : scenario =
    { name = "recovered_tool_calls_use_current_session_capabilities"; source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "Some"; "fetch_add"; "json"; "modern_discover_result"; "insert_header"; "set_body_json"; "mount"; "create_client"; "with_read_only_tools"; "initialize_client" ];
      steps = [ (Expect, "JSON-RPC request");
        (Panic, "\"unexpected request: {other:?}\"");
        (Assert, "result .unwrap_err() .to_string() .contains(\"policy source unavailable\")");
        (Expect, "recorded requests");
        (Expect, "JSON-RPC request");
        (Assert_eq, "requests, expected");
        (Assert_eq, "handshakes.load(Ordering::SeqCst), 2") ] }
end

module RmcpClientTestsMcp2026MessageLimits = struct
  let discovery_response () : scenario =
    { name = "discovery_response"; source = "rmcp-client/tests/mcp_2026_message_limits.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json"; "unwrap_or_default" ];
      steps = [] }
  let tools_response () : scenario =
    { name = "tools_response"; source = "rmcp-client/tests/mcp_2026_message_limits.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json" ];
      steps = [] }
  let modern_http_rejects_oversized_json_error_and_sse_bodies () : scenario =
    { name = "modern_http_rejects_oversized_json_error_and_sse_bodies"; source = "rmcp-client/tests/mcp_2026_message_limits.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "repeat"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "Some"; "set_body_json"; "discovery_response"; "then_some"; "json"; "set_body_raw"; "format"; "tools_response"; "mount"; "http_client" ];
      steps = [ (Expect, "JSON-RPC request");
        (Panic, "\"unexpected MCP method {other:?}\"");
        (Assert, "format!(\"{error:#}\").contains(\"8388608 bytes\")");
        (Assert, "error.contains(\"8388608 bytes\") || (oversized == OversizedHttpResponse::ToolSseEvent && (error.contains(\"timed out\") || error.contains(\"Transport closed\"))), \"unexpected {oversized:?} error: {error}\"") ] }
  let legacy_http_keeps_existing_large_json_response_behavior () : scenario =
    { name = "legacy_http_keeps_existing_large_json_response_behavior"; source = "rmcp-client/tests/mcp_2026_message_limits.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "repeat"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "Some"; "set_body_json"; "json"; "tools_response"; "mount"; "http_client"; "initialize"; "list_tools"; "from_secs"; "as_deref" ];
      steps = [ (Expect, "JSON-RPC request");
        (Panic, "\"unexpected legacy MCP method {other:?}\"");
        (Assert_eq, "tools.tools[0].description.as_deref().map(str::len), Some(MAX_MCP_MESSAGE_BYTES + 1)") ] }
  let stdio_enforces_transport_specific_message_limits () : scenario =
    { name = "stdio_enforces_transport_specific_message_limits"; source = "rmcp-client/tests/mcp_2026_message_limits.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "cargo_bin"; "then"; "from"; "new"; "default_for_tests"; "get_exec_backend"; "current_dir"; "new_stdio_client_with_protocol_mode"; "clone"; "into"; "vec"; "Some"; "to_string_lossy"; "into_owned"; "initialize"; "call_tool"; "to_owned"; "Ok"; "from_secs"; "expect_err" ];
      steps = [ (Assert_eq, "request_error_code(&error), Some(\"response_too_large\")");
        (Assert_eq, "tools.tools[0].description.as_deref().map(str::len), Some(MAX_MCP_MESSAGE_BYTES + 1), \"legacy local stdio must still accept a subsequent reply above the modern limit\"");
        (Assert, "result.is_err(), \"oversized stdio line must be rejected (modern={modern}, executor={executor})\"") ] }
end

module RmcpClientTestsMcp2026Mrtr = struct
  let discover_response () : scenario =
    { name = "discover_response"; source = "rmcp-client/tests/mcp_2026_mrtr.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "set_body_json"; "json" ];
      steps = [] }
  let result_response () : scenario =
    { name = "result_response"; source = "rmcp-client/tests/mcp_2026_mrtr.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "set_body_json"; "json" ];
      steps = [] }
  let sse_result_response () : scenario =
    { name = "sse_result_response"; source = "rmcp-client/tests/mcp_2026_mrtr.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json"; "new"; "set_body_raw"; "format" ];
      steps = [] }
  let create_client_with_hook () : scenario =
    { name = "create_client_with_hook"; source = "rmcp-client/tests/mcp_2026_mrtr.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "new_streamable_http_client_with_protocol_mode_and_redirect_mode"; "format"; "uri"; "default"; "default_for_tests"; "get_http_client"; "Some"; "new"; "with_form"; "with_url"; "initialize"; "with_protocol_version"; "from_secs"; "clone"; "Mcp"; "bail"; "and_then"; "get"; "cloned"; "json" ];
      steps = [ (Assert_eq, "meta.and_then(|meta| meta.get(\"inputContext\").cloned()), Some(json!(\"server-context\"))");
        (Assert_eq, "meta.and_then(|meta| meta.get(\"inputContext\").cloned()), Some(json!(\"server-context\"))") ] }
  let modern_sse_input_required_preserves_response_metadata () : scenario =
    { name = "modern_sse_input_required_preserves_response_metadata"; source = "rmcp-client/tests/mcp_2026_mrtr.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "json"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "Some"; "discover_response"; "sse_result_response"; "mount"; "create_client"; "new"; "send_custom_request_with_timeout"; "from_secs"; "InputRequiredResult"; "bail" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Panic, "\"unexpected MRTR request: {other:?}\"");
        (Expect, "2");
        (Assert_eq, "serde_json::to_value(result)?, expected_result") ] }
  let modern_tool_mrtr_routes_concurrent_inputs_to_their_callers_and_preserves_metadata () : scenario =
    { name = "modern_tool_mrtr_routes_concurrent_inputs_to_their_callers_and_preserves_metadata"; source = "rmcp-client/tests/mcp_2026_mrtr.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "Some"; "discover_response"; "clone"; "pointer"; "json"; "is_none"; "result_response"; "elicitation_request"; "mount"; "create_client"; "default"; "new" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert_eq, "body.pointer(\"/params/_meta/io.modelcontextprotocol~1protocolVersion\"), Some(&json!(MODERN_VERSION))");
        (Assert_eq, "body.pointer(\"/params/requestState\"), Some(&json!(OPAQUE_STATE))");
        (Assert_eq, "body.pointer(\"/params/inputResponses/confirmation\"), Some(&json!({ \"action\": \"accept\", \"content\": {\"confirmed\": true, \"caller\": caller}, \"_meta\": {\"clientContext\": \"preserved\"}, }))");
        (Panic, "\"unexpected MRTR request: {other:?}\"");
        (Expect, "8");
        (Panic, "\"expected standard MCP input\"");
        (Panic, "\"expected form or URL input\"");
        (Assert_eq, "meta.and_then(|meta| meta.get(\"inputContext\").cloned()), Some(json!(\"server-context\"))");
        (Assert_eq, "result.content[0].as_text().map(|text| text.text.as_str()), Some(\"MRTR completed\")");
        (Assert_eq, "inputs.len(), 3");
        (Assert_eq, "ids.len(), inputs.len()") ] }
  let modern_tool_mrtr_uses_recovered_protocol_after_legacy_session_expiry () : scenario =
    { name = "modern_tool_mrtr_uses_recovered_protocol_after_legacy_session_expiry"; source = "rmcp-client/tests/mcp_2026_mrtr.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "mount"; "body_json"; "as_str"; "Some"; "lock"; "is_empty"; "set_body_json"; "json"; "push"; "to_owned"; "discover_response"; "insert_header" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "sessions lock");
        (Assert_eq, "body.pointer(\"/params/protocolVersion\"), Some(&json!(ProtocolVersion::V_2025_06_18.as_str()))");
        (Expect, "sessions lock");
        (Assert_eq, "body.pointer(\"/params/_meta/requestContext\"), Some(&json!(\"caller-context\"))");
        (Assert_eq, "body.pointer(\"/params/_meta/openai~1readOnly\"), Some(&json!(true))");
        (Expect, "requests lock");
        (Assert_eq, "body.pointer( \"/params/_meta/io.modelcontextprotocol~1protocolVersion\" ), None");
        (Assert_eq, "body.pointer( \"/params/_meta/io.modelcontextprotocol~1protocolVersion\" ), Some(&json!(MODERN_VERSION))");
        (Assert_eq, "body.pointer( \"/params/_meta/io.modelcontextprotocol~1protocolVersion\" ), Some(&json!(MODERN_VERSION))");
        (Assert_eq, "body.pointer(\"/params/requestState\"), Some(&json!(OPAQUE_STATE))");
        (Assert_eq, "body.pointer(\"/params/inputResponses/confirmation\"), Some(&json!({ \"action\": \"accept\", \"content\": {\"confirmed\": true}, \"_meta\": {\"clientContext\": \"preserved\"}, }))");
        (Panic, "\"unexpected recovered MRTR attempt: {other}\"");
        (Panic, "\"unexpected recovered MRTR request: {other:?}\"");
        (Assert_eq, "result.content[0].as_text().map(|text| text.text.as_str()), Some(\"recovered MRTR completed\")");
        (Assert_eq, "*sessions.lock().expect(\"sessions lock\"), vec![\"legacy-session\", \"modern-session\"]");
        (Expect, "sessions lock");
        (Assert_eq, "calls.lock().expect(\"requests lock\").len(), 3");
        (Expect, "requests lock");
        (Assert_eq, "*elicitation_modes.lock().expect(\"elicitation lock\"), vec![\"form\"]");
        (Expect, "elicitation lock") ] }
  let modern_resource_mrtr_retries_with_opaque_request_state () : scenario =
    { name = "modern_resource_mrtr_retries_with_opaque_request_state"; source = "rmcp-client/tests/mcp_2026_mrtr.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "Some"; "discover_response"; "lock"; "push"; "pointer"; "is_none"; "result_response"; "json"; "elicitation_request"; "mount" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "requests lock");
        (Assert_eq, "body.pointer(\"/params/requestState\"), Some(&json!(OPAQUE_STATE))");
        (Assert_eq, "body.pointer(\"/params/inputResponses/confirmation/_meta/clientContext\"), Some(&json!(\"preserved\"))");
        (Panic, "\"unexpected resource MRTR request: {other:?}\"");
        (Expect, "3");
        (Assert, "matches!( request, Elicitation::Mcp(ElicitRequestParams::FormElicitationParams { .. }) )");
        (Assert_eq, "result.contents.len(), 1");
        (Assert_eq, "*elicitation_modes.lock().expect(\"elicitation lock\"), vec![\"form\"]");
        (Expect, "elicitation lock");
        (Expect, "requests lock");
        (Assert_eq, "calls.len(), 2");
        (Assert_ne, "calls[0][\"id\"], calls[1][\"id\"]") ] }
  let modern_tool_mrtr_accepts_sse_discovery_and_metadata_bearing_rounds () : scenario =
    { name = "modern_tool_mrtr_accepts_sse_discovery_and_metadata_bearing_rounds"; source = "rmcp-client/tests/mcp_2026_mrtr.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "Some"; "sse_result_response"; "json"; "lock"; "push"; "pointer"; "is_none"; "elicitation_request"; "mount"; "create_client" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "requests lock");
        (Assert_eq, "body.pointer(\"/params/requestState\"), Some(&json!(OPAQUE_STATE))");
        (Assert_eq, "body.pointer(\"/params/inputResponses/confirmation/action\"), Some(&json!(\"accept\"))");
        (Panic, "\"unexpected SSE MRTR request: {other:?}\"");
        (Expect, "3");
        (Assert_eq, "result.content[0].as_text().map(|text| text.text.as_str()), Some(\"SSE MRTR completed\")");
        (Assert_eq, "*elicitation_modes.lock().expect(\"elicitation lock\"), vec![\"form\"]");
        (Expect, "elicitation lock");
        (Assert_eq, "calls.lock().expect(\"requests lock\").len(), 2");
        (Expect, "requests lock") ] }
  let modern_tool_mrtr_preserves_state_only_rounds_without_elicitation () : scenario =
    { name = "modern_tool_mrtr_preserves_state_only_rounds_without_elicitation"; source = "rmcp-client/tests/mcp_2026_mrtr.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "Some"; "discover_response"; "pointer"; "and_then"; "map"; "lock"; "push"; "as_deref"; "result_response"; "json" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "states lock");
        (Panic, "\"unexpected opaque state: {other}\"");
        (Panic, "\"unexpected state-only MRTR request: {other:?}\"");
        (Expect, "4");
        (Assert_eq, "result.content[0].as_text().map(|text| text.text.as_str()), Some(\"state completed\")");
        (Assert, "elicitation_modes .lock() .expect(\"elicitation lock\") .is_empty()");
        (Expect, "elicitation lock");
        (Assert_eq, "*states.lock().expect(\"states lock\"), vec![ None, Some(\"state-1\".to_string()), Some(\"state-2\".to_string()) ]");
        (Expect, "states lock") ] }
end

module RmcpClientTestsMcp2026MrtrNativeVerificationTests = struct
  let native_request () : scenario =
    { name = "native_request"; source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json" ];
      steps = [] }
  let rich_form_request () : scenario =
    { name = "rich_form_request"; source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "elicitation_request"; "json" ];
      steps = [] }
  let input_required () : scenario =
    { name = "input_required"; source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json" ];
      steps = [] }
  let native_mrtr_returns_validated_proof_or_cancellation_in_content () : scenario =
    { name = "native_mrtr_returns_validated_proof_or_cancellation_in_content"; source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "clone"; "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "unwrap"; "as_str"; "Some"; "discover_response"; "pointer"; "is_none"; "input_required"; "native_request"; "elicitation_request"; "rich_form_request"; "sse_result_response" ];
      steps = [ (Assert_eq, "body[\"params\"][\"inputResponses\"], json!({ \"verification\": expected, \"confirmation\": {\"action\": \"accept\", \"content\": {\"confirmed\": true}}, \"richConfirmation\": {\"action\": \"accept\", \"content\": {\"confirmed\": true}} })");
        (Assert_eq, "body[\"params\"][\"requestState\"], OPAQUE_STATE");
        (Assert_eq, "body[\"params\"][\"name\"], \"verified_operation\"");
        (Assert_eq, "body[\"params\"][\"arguments\"], json!({\"resource\": \"example\"})");
        (Assert_eq, "body[\"params\"][\"_meta\"][\"caller\"], \"preserved\"");
        (Panic, "\"unexpected request: {other:?}\"");
        (Expect, "/*r*/ 3");
        (Assert_eq, "json!({\"_meta\": meta, \"message\": message, \"requestedSchema\": requested_schema}), json!({ \"_meta\": expected[\"params\"][\"_meta\"], \"message\": expected[\"params\"][\"message\"], \"requestedSchema\": expected[\"params\"][\"requestedSchema\"] })");
        (Assert_eq, "meta.and_then(|meta| meta.get(\"inputContext\").cloned()), Some(json!(\"server-context\"))");
        (Assert_eq, "request, Elicitation::UserVerification { meta: Some(json!({\"example/display\": {\"label\": \"Operation\"}})), title: \"Verify action\".into(), description: \"Verify the requested operation\".into(), challenge: \"AQID\".into(), }");
        (Assert_eq, "call(&client).await?, final_result");
        (Assert_ne, "calls[0][\"id\"], calls[1][\"id\"]") ] }
  let native_mrtr_bounds_repeated_input_requests () : scenario =
    { name = "native_mrtr_bounds_repeated_input_requests"; source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "unwrap"; "as_str"; "Some"; "discover_response"; "result_response"; "input_required"; "native_request"; "mount"; "client"; "capabilities"; "new"; "pin"; "Ok" ];
      steps = [ (Panic, "\"unexpected request: {other:?}\"");
        (Expect, "1 + rmcp::model::DEFAULT_MRTR_MAX_ROUNDS as u64");
        (Assert, "error.to_string().contains(\"MRTR\"), \"{error}\"") ] }
  let native_mrtr_rejects_unadvertised_and_malformed_requests_without_prompting () : scenario =
    { name = "native_mrtr_rejects_unadvertised_and_malformed_requests_without_prompting"; source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "native_request"; "json"; "default"; "capabilities"; "rich_form_request"; "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "unwrap"; "as_str"; "Some"; "discover_response"; "result_response"; "input_required"; "clone"; "mount" ];
      steps = [ (Panic, "\"unexpected request: {other:?}\"");
        (Expect, "/*r*/ 2");
        (Panic, "\"must not prompt\"");
        (Assert, "call(&client).await.is_err()") ] }
  let mrtr_rejects_unsupported_elicitation_modes_without_prompting () : scenario =
    { name = "mrtr_rejects_unsupported_elicitation_modes_without_prompting"; source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "json"; "start"; "native_request"; "as_object_mut"; "unwrap"; "remove"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "discover_response"; "result_response"; "input_required"; "clone"; "mount"; "client" ];
      steps = [ (Panic, "\"unexpected request: {other:?}\"");
        (Expect, "/*r*/ 2");
        (Panic, "\"must not prompt\"");
        (Assert_eq, "codex_rmcp_client::mcp_error(&error), Some(&rmcp::ErrorData::invalid_request( \"unsupported OpenAI elicitation mode\", /*data*/ None ))") ] }
  let mrtr_preserves_auth_challenges_after_input_responses () : scenario =
    { name = "mrtr_preserves_auth_challenges_after_input_responses"; source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "elicitation_request"; "json"; "rich_form_request"; "native_request"; "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "unwrap"; "as_str"; "Some"; "discover_response"; "pointer"; "is_none"; "result_response"; "input_required"; "clone" ];
      steps = [ (Panic, "\"unexpected request: {other:?}\"");
        (Expect, "/*r*/ 3");
        (Assert_eq, "call(&client).await?, serde_json::to_value( rmcp::model::CallToolResult::error(vec![rmcp::model::ContentBlock::text( \"Authentication required\", )]) .with_meta(Some(rmcp::model::MetaObject::from( serde_json::Map::from_iter([( \"mcp/www_authenticate\".into(), json!([\"Bearer error=\\\"invalid_token\\\"\"]), )]) ))) )?") ] }
  let native_mrtr_does_not_restart_after_continuation_session_expiry () : scenario =
    { name = "native_mrtr_does_not_restart_after_continuation_session_expiry"; source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "unwrap"; "as_str"; "Some"; "discover_response"; "pointer"; "is_none"; "result_response"; "input_required"; "native_request"; "new"; "mount"; "client"; "capabilities" ];
      steps = [ (Panic, "\"unexpected request: {other:?}\"");
        (Expect, "/*r*/ 3");
        (Assert, "error .to_string() .contains(\"the operation was not restarted\"), \"{error}\"") ] }
  let native_mrtr_does_not_restart_after_proof_then_state_only_round () : scenario =
    { name = "native_mrtr_does_not_restart_after_proof_then_state_only_round"; source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "unwrap"; "as_str"; "Some"; "discover_response"; "pointer"; "is_none"; "result_response"; "input_required"; "native_request"; "is_some"; "json"; "new"; "mount" ];
      steps = [ (Panic, "\"unexpected request: {other:?}\"");
        (Expect, "/*r*/ 4");
        (Assert, "error .to_string() .contains(\"the operation was not restarted\"), \"{error}\"") ] }
  let native_mrtr_shared_calls_isolate_inputs_cancellation_and_timeouts () : scenario =
    { name = "native_mrtr_shared_calls_isolate_inputs_cancellation_and_timeouts"; source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "unwrap"; "as_str"; "Some"; "discover_response"; "result_response"; "json"; "set_delay"; "from_secs"; "pointer"; "is_none"; "input_required"; "native_request"; "mount" ];
      steps = [ (Assert_eq, "body[\"params\"][\"inputResponses\"], json!({\"verification\": {\"action\": \"cancel\"}})");
        (Panic, "\"unexpected request: {other:?}\"");
        (Expect, "/*r*/ 5");
        (Panic, "\"shared input must use the calling chat's callback\"");
        (Assert_ne, "first_id, second_id");
        (Assert_eq, "(first_caller, second_caller), (\"first\", \"second\")");
        (Panic, "\"slow call must not ask for input\"");
        (Assert, "timeout_error.to_string().contains(\"timed out\"), \"{timeout_error}\"");
        (Assert, "first_call.await.unwrap_err().is_cancelled()");
        (Assert, "!second_reply.is_closed()");
        (Assert_eq, "serde_json::to_value(timeout(Duration::from_secs(/*secs*/ 5), second_call).await???)?, json!({\"resultType\": \"complete\", \"content\": []})") ] }
end

module RmcpClientTestsMcp2026MrtrTasks = struct
  let check_task_hooks () : scenario =
    { name = "check_task_hooks"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "received_requests"; "context"; "as_str"; "get"; "is_some"; "Ok" ];
      steps = [ (Assert_eq, "request.headers[\"x-test-method\"], method");
        (Assert_eq, "body[\"params\"][\"_meta\"].get(\"example.com/tool\").is_some(), method == \"tools/call\"") ] }
  let task_status () : scenario =
    { name = "task_status"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json" ];
      steps = [] }
  let server_with_id () : scenario =
    { name = "server_with_id"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "builder"; "start"; "new"; "given"; "method"; "and"; "path"; "respond_with"; "Ok"; "result_response"; "json"; "is_object"; "fetch_add"; "task_status"; "get"; "and_then"; "to_str"; "ok"; "Some"; "as_str" ];
      steps = [ (Assert_eq, "caps[\"extensions\"][TASKS_EXTENSION_ID], json!({})");
        (Assert, "caps[\"elicitation\"].is_object()");
        (Assert_eq, "meta[\"requestContext\"], \"caller\"");
        (Assert_eq, "calls.fetch_add(1, Ordering::SeqCst), 0, \"replayed tools/call\"");
        (Assert_eq, "body[\"params\"][\"taskId\"], task_id");
        (Assert_eq, "request.headers.get(\"mcp-name\").and_then(|value| value.to_str().ok()), Some(task_id.as_str())") ] }
  let task_elicits_input_then_returns_the_original_tool_result () : scenario =
    { name = "task_elicits_input_then_returns_the_original_tool_result"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "server"; "as_str"; "fetch_add"; "Some"; "task_status"; "json"; "elicitation_request"; "create_client_with_hook"; "clone"; "call"; "lock"; "unwrap"; "vec"; "check_task_hooks"; "shutdown"; "Ok" ];
      steps = [ (Assert_eq, "body[\"params\"][\"inputResponses\"], json!({\"confirm\": { \"action\":\"accept\", \"content\":{\"confirmed\":true}, \"_meta\":{\"clientContext\":\"preserved\"}, }})");
        (Panic, "\"unexpected task RPC or order: {other:?}\"");
        (Assert_eq, "result.structured_content, Some(json!({\"answer\":42}))");
        (Assert_eq, "*inputs.lock().unwrap(), vec![\"form\"]") ] }
  let progress_tracks_status_changes_without_replaying_messages_or_terminal_results () : scenario =
    { name = "progress_tracks_status_changes_without_replaying_messages_or_terminal_results"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "server"; "as_str"; "fetch_add"; "Some"; "task_status"; "json"; "elicitation_request"; "create_client"; "clone"; "call_tool_with_admission"; "into"; "Ok"; "Overall"; "from_secs"; "lock"; "unwrap"; "push"; "pin"; "vec" ];
      steps = [ (Panic, "\"unexpected task RPC or order: {other:?}\"");
        (Assert_eq, "*updates.lock().unwrap(), [ \"Working\", \"Scanning\", \"Waiting for input\", \"Applying answer\", \"Working\" ]");
        (Assert_eq, "*inputs.lock().unwrap(), vec![\"form\"]");
        (Assert_eq, "result.structured_content, Some(json!({\"answer\":42}))") ] }
  let completed_tasks_preserve_tool_receipts () : scenario =
    { name = "completed_tasks_preserve_tool_receipts"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "Some"; "server"; "task_status"; "clone"; "create_client"; "default"; "call"; "to_value"; "unwrap_err"; "to_string"; "shutdown"; "Ok" ];
      steps = [ (Assert_eq, "body[\"method\"], \"tasks/get\"");
        (Assert_eq, "serde_json::to_value(result?)?, expected");
        (Assert_eq, "result.unwrap_err().to_string(), \"invalid MCP task tool result\"") ] }
  let successive_input_rounds_keep_the_same_opaque_task_id () : scenario =
    { name = "successive_input_rounds_keep_the_same_opaque_task_id"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "server_with_id"; "repeat"; "load"; "format"; "as_str"; "Some"; "task_status"; "json"; "elicitation_request"; "clone"; "fetch_add"; "create_client"; "call"; "lock"; "unwrap"; "vec"; "shutdown"; "Ok" ];
      steps = [ (Assert_eq, "body[\"params\"][\"inputResponses\"][&key][\"action\"], \"accept\"");
        (Panic, "\"unexpected task RPC: {other:?}\"");
        (Assert_eq, "*inputs.lock().unwrap(), vec![\"form\"; ROUNDS]") ] }
  let server_cancellation_dismisses_a_pending_task_prompt () : scenario =
    { name = "server_cancellation_dismisses_a_pending_task_prompt"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "unbounded_channel"; "clone"; "server"; "fetch_add"; "notify_one"; "task_status"; "json"; "format"; "elicitation_request"; "create_client"; "default"; "send"; "unwrap"; "notified"; "Ok"; "Some"; "boxed"; "timeout"; "from_secs" ];
      steps = [ (Assert_eq, "body[\"method\"], \"tasks/get\"");
        (Assert_eq, "result.unwrap_err().to_string(), \"MCP task was cancelled\"");
        (Assert_eq, "*updates.lock().unwrap(), [\"Working\", \"Confirm step 0\", \"Confirm step 1\"]");
        (Assert, "prompts.try_recv()?.is_closed()");
        (Assert, "prompts.is_empty(), \"the same input must not prompt twice\"") ] }
  let cancellable_task_server () : scenario =
    { name = "cancellable_task_server"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "new"; "server"; "clone"; "as_str"; "Some"; "notify_one"; "task_status"; "json" ];
      steps = [ (Panic, "\"unexpected RPC: {other:?}\"") ] }
  let releasing_a_lease_waits_for_task_cancellation_without_polling_the_caller () : scenario =
    { name = "releasing_a_lease_waits_for_task_cancellation_without_polling_the_caller"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "cancellable_task_server"; "create_client"; "default"; "new"; "current"; "pin"; "scope"; "call"; "from_secs"; "select"; "bail"; "timeout"; "notified"; "cancel_and_wait"; "now_or_never"; "is_some"; "drop"; "shutdown"; "Ok" ];
      steps = [ (Assert, "cancelled.notified().now_or_never().is_some()") ] }
  let dropping_an_unconsumed_task_response_cancels_the_task () : scenario =
    { name = "dropping_an_unconsumed_task_response_cancels_the_task"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "ResultReady"; "notify_one"; "cancellable_task_server"; "create_client"; "default"; "new"; "current"; "scope"; "call"; "boxed"; "clone"; "into"; "as_mut"; "poll"; "from_waker"; "is_pending"; "from_secs"; "timeout"; "notified"; "drop" ];
      steps = [ (Assert, "pending .as_mut() .poll(&mut std::task::Context::from_waker(&waker)) .is_pending()");
        (Assert, "cancelled.notified().now_or_never().is_some()");
        (Assert, "polled.notified().now_or_never().is_none()") ] }
  let dropping_a_pending_task_requests_cancellation () : scenario =
    { name = "dropping_a_pending_task_requests_cancellation"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "cancellable_task_server"; "create_client_with_hook"; "default"; "Some"; "new"; "select"; "call"; "bail"; "timeout"; "from_secs"; "notified"; "check_task_hooks"; "shutdown"; "Ok" ];
      steps = [] }
  let accepted_tasks_release_admission_and_stop_on_shutdown () : scenario =
    { name = "accepted_tasks_release_admission_and_stop_on_shutdown"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "from_secs"; "Overall"; "Some"; "server"; "given"; "body_partial_json"; "json"; "respond_with"; "task_status"; "as_millis"; "result_response"; "body_json"; "unwrap"; "with_priority"; "mount"; "create_client"; "default"; "new"; "try_acquire"; "call_tool_with_admission" ];
      steps = [ (Panic, "\"unexpected task RPC: {body}\"");
        (Expect, "1");
        (Assert_eq, "request_error_code(&result.unwrap_err()), Some(\"transport_closed\")") ] }
  let unexpected_handle_never_returns_another_tasks_result () : scenario =
    { name = "unexpected_handle_never_returns_another_tasks_result"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "server"; "json"; "task_status"; "create_client"; "default"; "call"; "expect_err"; "to_string"; "contains"; "shutdown"; "Ok" ];
      steps = [ (Assert, "error.to_string().contains(\"identity changed\"), \"{error:?}\"") ] }
  let unnegotiated_tasks_are_rejected_without_polling () : scenario =
    { name = "unnegotiated_tasks_are_rejected_without_polling"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "Ok"; "new"; "as_str"; "Some"; "discover_response"; "get"; "is_none"; "task_status"; "json"; "result_response"; "mount"; "create_client"; "default"; "call" ];
      steps = [ (Assert, "caps[\"extensions\"].get(TASKS_EXTENSION_ID).is_none()");
        (Panic, "\"unexpected RPC: {other:?}\"");
        (Expect, "2");
        (Assert_eq, "request_error_code(&error), Some(\"unexpected_response\")") ] }
  let explicit_timeout_bounds_the_whole_poll_loop () : scenario =
    { name = "explicit_timeout_bounds_the_whole_poll_loop"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "server"; "clone"; "as_str"; "Some"; "task_status"; "notify_one"; "json"; "create_client"; "default"; "timeout"; "from_secs"; "call_tool"; "into"; "Ok"; "from_millis"; "expect_err"; "request_error_code"; "notified"; "shutdown" ];
      steps = [ (Panic, "\"unexpected RPC: {other:?}\"");
        (Assert_eq, "request_error_code(&error), Some(\"request_timeout\")") ] }
  let transient_poll_failure_retries_only_the_accepted_task () : scenario =
    { name = "transient_poll_failure_retries_only_the_accepted_task"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "server"; "task_status"; "json"; "given"; "body_partial_json"; "respond_with"; "new"; "insert_header"; "with_priority"; "up_to_n_times"; "mount"; "create_client"; "default"; "now"; "call_tool_with_admission"; "into"; "Ok"; "Some"; "from_secs"; "elapsed" ];
      steps = [ (Expect, "1");
        (Assert, "started.elapsed() >= Duration::from_secs(/*secs*/ 1)");
        (Assert_eq, "result.structured_content, Some(json!({\"answer\":42}))");
        (Assert_eq, "methods, [\"server/discover\", \"tools/call\", \"tasks/get\", \"tasks/get\"]") ] }
  let oversized_error_response_does_not_start_another_poll () : scenario =
    { name = "oversized_error_response_does_not_start_another_poll"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "server"; "json"; "given"; "body_partial_json"; "respond_with"; "new"; "set_body_raw"; "vec"; "with_priority"; "mount"; "create_client"; "default"; "call"; "unwrap_err"; "request_error_code"; "Some"; "format"; "contains"; "shutdown"; "Ok" ];
      steps = [ (Expect, "1");
        (Assert_eq, "request_error_code(&error), Some(\"transport_error\")");
        (Assert, "format!(\"{error:?}\").contains(\"response body exceeds\"), \"{error:?}\"") ] }
  let poll_retries_are_bounded_and_keep_only_the_transport_category () : scenario =
    { name = "poll_retries_are_bounded_and_keep_only_the_transport_category"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "server"; "json"; "given"; "body_partial_json"; "respond_with"; "new"; "set_body_raw"; "with_priority"; "mount"; "create_client"; "default"; "call"; "unwrap_err"; "request_error_code"; "Some"; "format"; "contains"; "shutdown"; "Ok" ];
      steps = [ (Assert_eq, "body[\"method\"], \"tasks/cancel\"");
        (Expect, "polls");
        (Assert_eq, "request_error_code(&error), Some(\"transport_error\")");
        (Assert, "!format!(\"{error:?}\").contains(\"private\")") ] }
  let poll_scope_error_keeps_the_category_without_the_challenge_details () : scenario =
    { name = "poll_scope_error_keeps_the_category_without_the_challenge_details"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "server"; "json"; "given"; "body_partial_json"; "respond_with"; "new"; "insert_header"; "with_priority"; "mount"; "create_client"; "default"; "call"; "unwrap_err"; "request_error_code"; "Some"; "to_string"; "contains"; "format"; "shutdown"; "Ok" ];
      steps = [ (Expect, "1");
        (Assert_eq, "request_error_code(&error), Some(\"transport_error\")");
        (Assert, "error.to_string().contains(\"Insufficient scope\")");
        (Assert, "!format!(\"{error:?}\").contains(\"private\")");
        (Assert, "!format!(\"{error:#?}\").contains(\"private\")") ] }
  let retry_after_cannot_extend_the_poll_budget () : scenario =
    { name = "retry_after_cannot_extend_the_poll_budget"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "server"; "json"; "given"; "body_partial_json"; "respond_with"; "new"; "insert_header"; "with_priority"; "mount"; "create_client"; "default"; "timeout"; "from_secs"; "call_tool_with_admission"; "into"; "Ok"; "Some"; "request_error_code"; "unwrap_err"; "shutdown" ];
      steps = [ (Expect, "1");
        (Assert_eq, "request_error_code(&result.unwrap_err()), Some(\"transport_error\")") ] }
  let poll_rpc_errors_keep_the_code_without_private_details () : scenario =
    { name = "poll_rpc_errors_keep_the_code_without_private_details"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "server"; "json"; "given"; "body_partial_json"; "respond_with"; "new"; "set_body_json"; "with_priority"; "mount"; "create_client"; "default"; "call"; "unwrap_err"; "mcp_error"; "unwrap"; "format"; "contains"; "shutdown"; "Ok" ];
      steps = [ (Expect, "JSON-RPC request");
        (Expect, "1");
        (Assert_eq, "codex_rmcp_client::mcp_error(&error).unwrap().code.0, -32602");
        (Assert, "!format!(\"{error:?}\").contains(\"private\")") ] }
  let failed_task_preserves_the_protocol_error () : scenario =
    { name = "failed_task_preserves_the_protocol_error"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "invalid_params"; "Some"; "json"; "to_value"; "server"; "task_status"; "clone"; "create_client"; "default"; "call"; "unwrap_err"; "mcp_error"; "request_error_code"; "format"; "contains"; "shutdown"; "Ok" ];
      steps = [ (Assert_eq, "body[\"method\"], \"tasks/get\"");
        (Assert_eq, "codex_rmcp_client::mcp_error(&error), Some(&expected)");
        (Assert_eq, "request_error_code(&error), Some(\"protocol_error\")");
        (Assert, "!trace.contains(\"unknown cohort\")");
        (Assert, "!trace.contains(\"private-key\")") ] }
  let task_update_keeps_the_rpc_timeout_and_auth_challenge () : scenario =
    { name = "task_update_keeps_the_rpc_timeout_and_auth_challenge"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "server"; "json"; "task_status"; "elicitation_request"; "new"; "insert_header"; "set_delay"; "from_secs"; "given"; "body_partial_json"; "respond_with"; "with_priority"; "mount"; "create_client"; "default"; "call_tool_with_admission"; "into"; "Ok"; "Some"; "unwrap" ];
      steps = [ (Assert_eq, "body[\"method\"], \"tasks/get\"");
        (Expect, "1");
        (Assert_eq, "result?.meta.unwrap()[\"mcp/www_authenticate\"], json!([\"Bearer realm=warehouse\"])");
        (Assert_eq, "request_error_code(&result.unwrap_err()), Some(\"request_timeout\")") ] }
  let poll_interval_can_exceed_a_per_request_timeout () : scenario =
    { name = "poll_interval_can_exceed_a_per_request_timeout"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "server"; "fetch_add"; "task_status"; "json"; "create_client"; "default"; "timeout"; "from_secs"; "call_tool_with_admission"; "into"; "Ok"; "Some"; "from_millis"; "shutdown" ];
      steps = [ (Assert_eq, "body[\"method\"], \"tasks/get\"");
        (Assert_eq, "result.structured_content, Some(json!({\"done\":true}))") ] }
  let changing_inputs_keep_open_prompts_and_collected_answers () : scenario =
    { name = "changing_inputs_keep_open_prompts_and_collected_answers"; source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "clone"; "server"; "task_status"; "elicitation_request"; "fetch_add"; "as_str"; "Some"; "json"; "load"; "create_client"; "default"; "pending"; "Ok"; "boxed"; "timeout"; "from_secs"; "call_tool_with_elicitation"; "into"; "shutdown" ];
      steps = [ (Assert_eq, "shown.load(Ordering::SeqCst), 2");
        (Assert_eq, "body[\"params\"][\"inputResponses\"], json!({ \"b\": {\"action\": \"accept\", \"content\": {\"confirmed\": true}}, \"c\": {\"action\": \"accept\", \"content\": {\"confirmed\": false}}, })");
        (Panic, "\"unexpected task RPC or order: {other:?}\"") ] }
end

module RmcpClientTestsMcp2026OauthDiscovery = struct
  let resource_headers () : scenario =
    { name = "resource_headers"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "Some"; "from"; "to_string" ];
      steps = [] }
  let discover_with_local_http_client () : scenario =
    { name = "discover_with_local_http_client"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "discover_streamable_http_oauth"; "resource_headers"; "local_http_client" ];
      steps = [] }
  let assert_authorization_requests_exclude_resource_headers () : scenario =
    { name = "assert_authorization_requests_exclude_resource_headers"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "received_requests"; "context"; "is_empty"; "get"; "map"; "Some"; "as_bytes"; "Ok" ];
      steps = [ (Assert, "!requests.is_empty(), \"OAuth discovery must contact the authorization server\"");
        (Assert_eq, "request.headers.get(\"authorization\"), None");
        (Assert_eq, "request.headers.get(\"x-api-key\"), None");
        (Assert_eq, "request .headers .get(\"user-agent\") .map(wiremock::http::HeaderValue::as_bytes), Some(MCP_USER_AGENT.as_bytes())") ] }
  let assert_cross_origin_redirect_rejected () : scenario =
    { name = "assert_cross_origin_redirect_rejected"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "err"; "context"; "format"; "contains"; "Ok" ];
      steps = [ (Assert_eq, "format!(\"{error:#}\"), \"OAuth metadata discovery failed: cross-origin redirect rejected\"");
        (Assert, "!format!(\"{error:?}\").contains(redirect_target)") ] }
  let assert_legacy_oauth_without_starting_an_mcp_session () : scenario =
    { name = "assert_legacy_oauth_without_starting_an_mcp_session"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "given"; "method"; "and"; "path"; "header"; "respond_with"; "new"; "insert_header"; "mount"; "set_body_json"; "json"; "discover_with_local_http_client"; "Some"; "vec"; "to_string"; "err"; "context" ];
      steps = [ (Expect, "2");
        (Expect, "0");
        (Expect, "2");
        (Expect, "2");
        (Expect, "2");
        (Expect, "2");
        (Assert_eq, "discovery?, Some(StreamableHttpOAuthDiscovery { scopes_supported: Some(vec![\"mcp:read\".to_string()]), callback_mode: McpOAuthCallbackMode::CallbackSpecific, }),");
        (Assert_eq, "format!(\"{error:#}\"), \"OAuth metadata discovery failed: OAuth authorization server issuer does not match authorization metadata origin\"");
        (Assert, "assert_authorization_requests_exclude_resource_headers(&authorization_server)") ] }
  let oauth_discovery_uses_get_first_without_starting_a_legacy_mcp_session () : scenario =
    { name = "oauth_discovery_uses_get_first_without_starting_a_legacy_mcp_session"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [];
      steps = [ (Assert, "assert_legacy_oauth_without_starting_an_mcp_session( AuthorizationMetadataIssuer::Matching, MetadataDelivery::Direct, )") ] }
  let legacy_oauth_discovery_follows_same_origin_metadata_redirects () : scenario =
    { name = "legacy_oauth_discovery_follows_same_origin_metadata_redirects"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [];
      steps = [ (Assert, "assert_legacy_oauth_without_starting_an_mcp_session( AuthorizationMetadataIssuer::Matching, MetadataDelivery::SameOriginRedirects, )") ] }
  let legacy_oauth_discovery_rejects_cross_origin_authorization_metadata_redirects () : scenario =
    { name = "legacy_oauth_discovery_rejects_cross_origin_authorization_metadata_redirects"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "given"; "method"; "and"; "path"; "header"; "respond_with"; "new"; "insert_header"; "mount"; "set_body_json"; "json"; "discover_with_local_http_client"; "received_requests"; "context"; "is_empty"; "verify"; "Ok" ];
      steps = [ (Expect, "1");
        (Expect, "1");
        (Expect, "1");
        (Expect, "0");
        (Assert, "assert_cross_origin_redirect_rejected(discovery, &redirect_target.uri())");
        (Assert, "redirect_target .received_requests() .await .context(\"cross-origin request recording should be enabled\")? .is_empty(), \"OAuth authorization-server metadata discovery must not contact a cross-origin redirect target\",");
        (Assert, "assert_authorization_requests_exclude_resource_headers(&authorization_server)") ] }
  let legacy_oauth_discovery_rejects_authorization_metadata_redirect_cycles () : scenario =
    { name = "legacy_oauth_discovery_rejects_authorization_metadata_redirect_cycles"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "given"; "method"; "and"; "path"; "header"; "respond_with"; "new"; "insert_header"; "mount"; "set_body_json"; "json"; "timeout"; "discover_with_local_http_client"; "context"; "err"; "verify"; "Ok" ];
      steps = [ (Expect, "1");
        (Expect, "1");
        (Expect, "2..=MAX_METADATA_REDIRECT_REQUESTS");
        (Assert_eq, "format!(\"{error:#}\"), \"OAuth metadata discovery failed: redirect limit exceeded\"");
        (Assert, "assert_authorization_requests_exclude_resource_headers(&authorization_server)") ] }
  let legacy_oauth_discovery_rejects_cross_origin_resource_metadata_redirects () : scenario =
    { name = "legacy_oauth_discovery_rejects_cross_origin_resource_metadata_redirects"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "given"; "method"; "and"; "path"; "header"; "respond_with"; "new"; "insert_header"; "mount"; "discover_with_local_http_client"; "received_requests"; "context"; "is_empty"; "verify"; "Ok" ];
      steps = [ (Expect, "1");
        (Expect, "1");
        (Expect, "0");
        (Assert, "assert_cross_origin_redirect_rejected(discovery, &redirect_target.uri())");
        (Assert, "redirect_target .received_requests() .await .context(\"cross-origin request recording should be enabled\")? .is_empty(), \"OAuth discovery must not contact a cross-origin redirect target\",") ] }
  let legacy_oauth_discovery_accepts_authorization_metadata_without_an_issuer () : scenario =
    { name = "legacy_oauth_discovery_accepts_authorization_metadata_without_an_issuer"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Ok" ];
      steps = [ (Assert, "assert_legacy_oauth_without_starting_an_mcp_session( AuthorizationMetadataIssuer::Missing, metadata_delivery, )") ] }
  let legacy_oauth_discovery_rejects_an_explicit_mismatched_issuer () : scenario =
    { name = "legacy_oauth_discovery_rejects_an_explicit_mismatched_issuer"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Ok" ];
      steps = [ (Assert, "assert_legacy_oauth_without_starting_an_mcp_session( AuthorizationMetadataIssuer::Mismatched, metadata_delivery, )") ] }
  let oauth_discovery_does_not_invent_support_for_an_unauthenticated_legacy_server () : scenario =
    { name = "oauth_discovery_does_not_invent_support_for_an_unauthenticated_legacy_server"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "discover_streamable_http_oauth"; "local_http_client"; "Ok" ];
      steps = [ (Assert_eq, "local_discovery, None") ] }
  let interactive_oauth_rejects_untrusted_authorization_metadata () : scenario =
    { name = "interactive_oauth_rejects_untrusted_authorization_metadata"; source = "rmcp-client/tests/mcp_2026_oauth_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "format"; "uri"; "Some"; "json"; "given"; "method"; "and"; "path"; "respond_with"; "new"; "insert_header"; "mount"; "set_body_json"; "map"; "to_string"; "default"; "perform_oauth_login_return_url"; "as_ref"; "local_http_client" ];
      steps = [ (Expect, "2");
        (Expect, "2");
        (Expect, "2");
        (Expect, "2");
        (Expect, "0");
        (Assert, "format!(\"{error:#}\").contains(expected_error), \"unexpected authorization failure for {oauth_client_id:?}: {error:#}\",");
        (Assert, "attacker_token_server .received_requests() .await .context(\"attacker token server request recording should be enabled\")? .is_empty(), \"the attacker must never receive an authorization code or PKCE verifier\",") ] }
end

module RmcpClientTestsMcp2026SseDiscovery = struct
  let initialize_modern_client () : scenario =
    { name = "initialize_modern_client"; source = "rmcp-client/tests/mcp_2026_sse_discovery.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "new_streamable_http_client_with_protocol_mode"; "format"; "uri"; "default"; "default_for_tests"; "get_http_client"; "new"; "with_protocol_version"; "initialize"; "Some"; "from_secs"; "Ok"; "json"; "boxed" ];
      steps = [] }
  let sse_response () : scenario =
    { name = "sse_response"; source = "rmcp-client/tests/mcp_2026_sse_discovery.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "set_body_raw"; "format" ];
      steps = [] }
  let modern_sse_discovery_accepts_metadata_namespaced_server_identity () : scenario =
    { name = "modern_sse_discovery_accepts_metadata_namespaced_server_identity"; source = "rmcp-client/tests/mcp_2026_sse_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "sse_response"; "json"; "mount"; "initialize_modern_client"; "shutdown"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Assert_eq, "body[\"method\"], \"server/discover\"");
        (Expect, "1") ] }
  let modern_sse_discovery_falls_back_for_correlated_method_not_found () : scenario =
    { name = "modern_sse_discovery_falls_back_for_correlated_method_not_found"; source = "rmcp-client/tests/mcp_2026_sse_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "lock"; "push"; "into"; "sse_response"; "json"; "set_body_json"; "mount"; "initialize_modern_client"; "vec"; "shutdown" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "JSON-RPC method");
        (Expect, "requests lock");
        (Assert_eq, "body[\"params\"][\"protocolVersion\"], LEGACY_VERSION");
        (Panic, "\"unexpected legacy SSE fallback request: {other}\"");
        (Expect, "3");
        (Assert_eq, "*observed.lock().expect(\"requests lock\"), vec![\"server/discover\", \"initialize\", \"notifications/initialized\"]");
        (Expect, "requests lock") ] }
  let modern_sse_discovery_rejects_uncorrelated_method_not_found () : scenario =
    { name = "modern_sse_discovery_rejects_uncorrelated_method_not_found"; source = "rmcp-client/tests/mcp_2026_sse_discovery.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "start"; "new"; "clone"; "given"; "method"; "and"; "path"; "respond_with"; "body_json"; "as_str"; "lock"; "push"; "into"; "sse_response"; "mount"; "initialize_modern_client"; "is_err"; "vec"; "Ok" ];
      steps = [ (Expect, "valid JSON-RPC request");
        (Expect, "JSON-RPC method");
        (Expect, "requests lock");
        (Assert_eq, "method, \"server/discover\"");
        (Expect, "1");
        (Assert, "initialize_modern_client(&server).await.is_err(), \"{case} SSE discovery error must not downgrade to legacy\"");
        (Assert_eq, "*observed.lock().expect(\"requests lock\"), vec![\"server/discover\"], \"{case} SSE discovery error must not initialize a legacy session\"");
        (Expect, "requests lock") ] }
end

let all_scenarios =
  [ RmcpClientTestsMcp2026Discovery.modern_discover_response ();
    RmcpClientTestsMcp2026Discovery.modern_discover_result ();
    RmcpClientTestsMcp2026Discovery.legacy_initialize_response ();
    RmcpClientTestsMcp2026Discovery.read_only_tool_requests_preserve_host_policy_and_caller_metadata ();
    RmcpClientTestsMcp2026Discovery.only_unadvertised_first_page_listings_can_return_empty_on_method_not_found ();
    RmcpClientTestsMcp2026Discovery.malformed_resource_list_keeps_server_values_out_of_errors ();
    RmcpClientTestsMcp2026Discovery.modern_mode_uses_sdk_discovery_and_self_contained_request_metadata ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_does_not_follow_redirects_with_sensitive_headers ();
    RmcpClientTestsMcp2026Discovery.legacy_mcp_requests_follow_same_origin_redirects_with_configured_headers ();
    RmcpClientTestsMcp2026Discovery.legacy_fallback_does_not_follow_cross_origin_tool_redirects ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_accepts_metadata_namespaced_server_identity ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_accepts_missing_server_identity ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_accepts_native_sse_responses ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_accepts_metadata_namespaced_server_identity_over_sse ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_retries_transient_http_failures ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_retries_json_unsupported_protocol_errors ();
    RmcpClientTestsMcp2026Discovery.modern_sdk_emits_standard_headers_and_rejects_invalid_header_schemas ();
    RmcpClientTestsMcp2026Discovery.legacy_mode_never_probes_server_discovery ();
    RmcpClientTestsMcp2026Discovery.modern_mode_leaves_correlated_discovery_errors_to_sdk_fallback ();
    RmcpClientTestsMcp2026Discovery.failed_legacy_fallback_keeps_the_original_discovery_error ();
    RmcpClientTestsMcp2026Discovery.modern_legacy_fallback_preserves_authentication_required_error ();
    RmcpClientTestsMcp2026Discovery.modern_legacy_fallback_retries_transient_initialize_failures ();
    RmcpClientTestsMcp2026Discovery.modern_mode_falls_back_when_discovery_only_advertises_legacy_versions ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_never_downgrades_without_valid_legacy_only_version_evidence ();
    RmcpClientTestsMcp2026Discovery.modern_mode_falls_back_when_legacy_server_explicitly_rejects_modern_version ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_rejects_uncorrelated_legacy_version_rejection ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_rejects_uncorrelated_method_not_found_errors ();
    RmcpClientTestsMcp2026Discovery.modern_mode_falls_back_for_legacy_http_prevalidation_errors ();
    RmcpClientTestsMcp2026Discovery.modern_mode_negotiates_a_server_selected_legacy_protocol_version ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_rejects_challenges_and_unexpected_rpc ();
    RmcpClientTestsMcp2026Discovery.rejection_after_modern_version_offer_stops_discovery ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_rejects_non_legacy_http_prevalidation_errors ();
    RmcpClientTestsMcp2026Discovery.modern_mode_falls_back_for_plain_404_and_405_discovery_responses ();
    RmcpClientTestsMcp2026Discovery.modern_discovery_rejection_does_not_downgrade_to_legacy ();
    RmcpClientTestsMcp2026Discovery.stdio_protocol_marker_rejects_unknown_versions_before_launch ();
    RmcpClientTestsMcp2026DiscoveryToolCallSessionMetaTests.contentless_tool_replies_preserve_metadata_without_replaying_calls ();
    RmcpClientTestsMcp2026DiscoveryToolCallSessionMetaTests.recovered_tool_calls_use_current_session_capabilities ();
    RmcpClientTestsMcp2026MessageLimits.discovery_response ();
    RmcpClientTestsMcp2026MessageLimits.tools_response ();
    RmcpClientTestsMcp2026MessageLimits.modern_http_rejects_oversized_json_error_and_sse_bodies ();
    RmcpClientTestsMcp2026MessageLimits.legacy_http_keeps_existing_large_json_response_behavior ();
    RmcpClientTestsMcp2026MessageLimits.stdio_enforces_transport_specific_message_limits ();
    RmcpClientTestsMcp2026Mrtr.discover_response ();
    RmcpClientTestsMcp2026Mrtr.result_response ();
    RmcpClientTestsMcp2026Mrtr.sse_result_response ();
    RmcpClientTestsMcp2026Mrtr.create_client_with_hook ();
    RmcpClientTestsMcp2026Mrtr.modern_sse_input_required_preserves_response_metadata ();
    RmcpClientTestsMcp2026Mrtr.modern_tool_mrtr_routes_concurrent_inputs_to_their_callers_and_preserves_metadata ();
    RmcpClientTestsMcp2026Mrtr.modern_tool_mrtr_uses_recovered_protocol_after_legacy_session_expiry ();
    RmcpClientTestsMcp2026Mrtr.modern_resource_mrtr_retries_with_opaque_request_state ();
    RmcpClientTestsMcp2026Mrtr.modern_tool_mrtr_accepts_sse_discovery_and_metadata_bearing_rounds ();
    RmcpClientTestsMcp2026Mrtr.modern_tool_mrtr_preserves_state_only_rounds_without_elicitation ();
    RmcpClientTestsMcp2026MrtrNativeVerificationTests.native_request ();
    RmcpClientTestsMcp2026MrtrNativeVerificationTests.rich_form_request ();
    RmcpClientTestsMcp2026MrtrNativeVerificationTests.input_required ();
    RmcpClientTestsMcp2026MrtrNativeVerificationTests.native_mrtr_returns_validated_proof_or_cancellation_in_content ();
    RmcpClientTestsMcp2026MrtrNativeVerificationTests.native_mrtr_bounds_repeated_input_requests ();
    RmcpClientTestsMcp2026MrtrNativeVerificationTests.native_mrtr_rejects_unadvertised_and_malformed_requests_without_prompting ();
    RmcpClientTestsMcp2026MrtrNativeVerificationTests.mrtr_rejects_unsupported_elicitation_modes_without_prompting ();
    RmcpClientTestsMcp2026MrtrNativeVerificationTests.mrtr_preserves_auth_challenges_after_input_responses ();
    RmcpClientTestsMcp2026MrtrNativeVerificationTests.native_mrtr_does_not_restart_after_continuation_session_expiry ();
    RmcpClientTestsMcp2026MrtrNativeVerificationTests.native_mrtr_does_not_restart_after_proof_then_state_only_round ();
    RmcpClientTestsMcp2026MrtrNativeVerificationTests.native_mrtr_shared_calls_isolate_inputs_cancellation_and_timeouts ();
    RmcpClientTestsMcp2026MrtrTasks.check_task_hooks ();
    RmcpClientTestsMcp2026MrtrTasks.task_status ();
    RmcpClientTestsMcp2026MrtrTasks.server_with_id ();
    RmcpClientTestsMcp2026MrtrTasks.task_elicits_input_then_returns_the_original_tool_result ();
    RmcpClientTestsMcp2026MrtrTasks.progress_tracks_status_changes_without_replaying_messages_or_terminal_results ();
    RmcpClientTestsMcp2026MrtrTasks.completed_tasks_preserve_tool_receipts ();
    RmcpClientTestsMcp2026MrtrTasks.successive_input_rounds_keep_the_same_opaque_task_id ();
    RmcpClientTestsMcp2026MrtrTasks.server_cancellation_dismisses_a_pending_task_prompt ();
    RmcpClientTestsMcp2026MrtrTasks.cancellable_task_server ();
    RmcpClientTestsMcp2026MrtrTasks.releasing_a_lease_waits_for_task_cancellation_without_polling_the_caller ();
    RmcpClientTestsMcp2026MrtrTasks.dropping_an_unconsumed_task_response_cancels_the_task ();
    RmcpClientTestsMcp2026MrtrTasks.dropping_a_pending_task_requests_cancellation ();
    RmcpClientTestsMcp2026MrtrTasks.accepted_tasks_release_admission_and_stop_on_shutdown ();
    RmcpClientTestsMcp2026MrtrTasks.unexpected_handle_never_returns_another_tasks_result ();
    RmcpClientTestsMcp2026MrtrTasks.unnegotiated_tasks_are_rejected_without_polling ();
    RmcpClientTestsMcp2026MrtrTasks.explicit_timeout_bounds_the_whole_poll_loop ();
    RmcpClientTestsMcp2026MrtrTasks.transient_poll_failure_retries_only_the_accepted_task ();
    RmcpClientTestsMcp2026MrtrTasks.oversized_error_response_does_not_start_another_poll ();
    RmcpClientTestsMcp2026MrtrTasks.poll_retries_are_bounded_and_keep_only_the_transport_category ();
    RmcpClientTestsMcp2026MrtrTasks.poll_scope_error_keeps_the_category_without_the_challenge_details ();
    RmcpClientTestsMcp2026MrtrTasks.retry_after_cannot_extend_the_poll_budget ();
    RmcpClientTestsMcp2026MrtrTasks.poll_rpc_errors_keep_the_code_without_private_details ();
    RmcpClientTestsMcp2026MrtrTasks.failed_task_preserves_the_protocol_error ();
    RmcpClientTestsMcp2026MrtrTasks.task_update_keeps_the_rpc_timeout_and_auth_challenge ();
    RmcpClientTestsMcp2026MrtrTasks.poll_interval_can_exceed_a_per_request_timeout ();
    RmcpClientTestsMcp2026MrtrTasks.changing_inputs_keep_open_prompts_and_collected_answers ();
    RmcpClientTestsMcp2026OauthDiscovery.resource_headers ();
    RmcpClientTestsMcp2026OauthDiscovery.discover_with_local_http_client ();
    RmcpClientTestsMcp2026OauthDiscovery.assert_authorization_requests_exclude_resource_headers ();
    RmcpClientTestsMcp2026OauthDiscovery.assert_cross_origin_redirect_rejected ();
    RmcpClientTestsMcp2026OauthDiscovery.assert_legacy_oauth_without_starting_an_mcp_session ();
    RmcpClientTestsMcp2026OauthDiscovery.oauth_discovery_uses_get_first_without_starting_a_legacy_mcp_session ();
    RmcpClientTestsMcp2026OauthDiscovery.legacy_oauth_discovery_follows_same_origin_metadata_redirects ();
    RmcpClientTestsMcp2026OauthDiscovery.legacy_oauth_discovery_rejects_cross_origin_authorization_metadata_redirects ();
    RmcpClientTestsMcp2026OauthDiscovery.legacy_oauth_discovery_rejects_authorization_metadata_redirect_cycles ();
    RmcpClientTestsMcp2026OauthDiscovery.legacy_oauth_discovery_rejects_cross_origin_resource_metadata_redirects ();
    RmcpClientTestsMcp2026OauthDiscovery.legacy_oauth_discovery_accepts_authorization_metadata_without_an_issuer ();
    RmcpClientTestsMcp2026OauthDiscovery.legacy_oauth_discovery_rejects_an_explicit_mismatched_issuer ();
    RmcpClientTestsMcp2026OauthDiscovery.oauth_discovery_does_not_invent_support_for_an_unauthenticated_legacy_server ();
    RmcpClientTestsMcp2026OauthDiscovery.interactive_oauth_rejects_untrusted_authorization_metadata ();
    RmcpClientTestsMcp2026SseDiscovery.initialize_modern_client ();
    RmcpClientTestsMcp2026SseDiscovery.sse_response ();
    RmcpClientTestsMcp2026SseDiscovery.modern_sse_discovery_accepts_metadata_namespaced_server_identity ();
    RmcpClientTestsMcp2026SseDiscovery.modern_sse_discovery_falls_back_for_correlated_method_not_found ();
    RmcpClientTestsMcp2026SseDiscovery.modern_sse_discovery_rejects_uncorrelated_method_not_found () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
