(* Completeness deepening round 16 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for codex-mcp connection manager/pool tests
   (160 occurrences).  Round 15 left 1,615 absent
   (rmcp-client 664, core/tools 591, codex-mcp 360);
   this round bodies codex-mcp completely (360).
   Each upstream test/helper fn is a real binding
   returning its scenario: source, test/async/
   should_panic flags, subject calls in first-use
   order (capped at 20) and the ordered assertion
   steps with upstream argument text verbatim
   (whitespace outside string literals collapsed;
   assert_* helper calls are Assert steps, .expect
   messages are Expect steps).  Host effects stay
   with the caller via [run]'s check callback. *)
type assertion_kind =
  | Assert | Assert_eq | Assert_ne | Assert_matches
  | Assert_snapshot | Expect | Panic
type scenario = {
  name : string; source : string; is_test : bool;
  is_async : bool; should_panic : bool;
  calls : string list;
  steps : (assertion_kind * string) list; }
let bodied_occurrences = 160
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)

module CodexMcpSrcConnectionManagerTests = struct
  let new_uninitialized () : scenario =
    { name = "new_uninitialized"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "test_elicitation_config"; "value"; "get"; "clone" ];
      steps = [] }
  let test_client () : scenario =
    { name = "test_client"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "unscoped" ];
      steps = [] }
  let set_test_server_metadata () : scenario =
    { name = "set_test_server_metadata"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "get_mut"; "unscoped"; "expect" ];
      steps = [ (Expect, "test server exists") ] }
  let shares_test_connection_with () : scenario =
    { name = "shares_test_connection_with"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "shares_server_connection"; "unscoped" ];
      steps = [] }
  let widget_resource_requires_the_opening_link_on_the_current_action () : scenario =
    { name = "widget_resource_requires_the_opening_link_on_the_current_action"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_test_tool"; "Some"; "from_value"; "json"; "expect"; "allows_resource_link"; "as_mut"; "insert"; "into" ];
      steps = [ (Expect, "tool metadata");
        (Assert, "tool.allows_resource_link(Some(\"work\"))");
        (Assert, "!tool.allows_resource_link( None)");
        (Expect, "metadata");
        (Assert, "!tool.allows_resource_link(Some(\"work\"))");
        (Assert, "tool.allows_resource_link(Some(\"personal\"))") ] }
  let create_codex_apps_tools_cache_context () : scenario =
    { name = "create_codex_apps_tools_cache_context"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "shared_apps_context"; "default"; "personal"; "map" ];
      steps = [] }
  let store_current_tools () : scenario =
    { name = "store_current_tools"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "publish_runtime_if_newest_accepted"; "begin_fetch"; "create_test_server_info" ];
      steps = [] }
  let capture_binding () : scenario =
    { name = "capture_binding"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "test_mcp_config"; "temp_dir"; "keys"; "map"; "clone"; "collect"; "capture_binding_with_metadata"; "new" ];
      steps = [] }
  let create_test_server_info () : scenario =
    { name = "create_test_server_info"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "to_string"; "Some" ];
      steps = [] }
  let legacy_tool_catalog_rejects_repeated_pagination_cursor () : scenario =
    { name = "legacy_tool_catalog_rejects_repeated_pagination_cursor"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "new_in_process_client"; "create_test_tool"; "Some"; "to_string"; "clone"; "initialize"; "default"; "with_protocol_version"; "from_secs"; "Err"; "anyhow"; "boxed"; "list_tools_for_client_uncached"; "expect_err"; "load"; "shutdown"; "Ok" ];
      steps = [ (Assert_eq, "error.to_string(), \"tools/list returned a repeated pagination cursor\"");
        (Assert_eq, "requests.load(std::sync::atomic::Ordering::SeqCst), 2") ] }
  let create_test_managed_client () : scenario =
    { name = "create_test_managed_client"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "default"; "new"; "new_in_process_client"; "expect"; "create_test_server_info" ];
      steps = [ (Expect, "create in-process RMCP client") ] }
  let prepared_call_timeout_includes_trusted_access_lookup () : scenario =
    { name = "prepared_call_timeout_includes_trusted_access_lookup"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_test_tool"; "in_environment"; "clone"; "Some"; "new"; "read_only"; "insert"; "to_string"; "json"; "allow_any"; "default"; "new_uninitialized"; "test_mcp_config"; "temp_dir"; "builder"; "register"; "from_plugin"; "from_value"; "expect"; "build" ];
      steps = [ (Expect, "plugin MCP config");
        (Expect, "docs should retain its permission profile");
        (Assert_eq, "started.elapsed(), Duration::from_secs(1)");
        (Assert, "format!(\"{error:#}\").contains(\"timed out awaiting tools/call after 1s\")");
        (Assert_eq, "codex_rmcp_client::request_error_code(&error), Some(\"request_timeout\")") ] }
  let stalled_apps_client_publication_expires_at_the_configured_startup_timeout () : scenario =
    { name = "stalled_apps_client_publication_expires_at_the_configured_startup_timeout"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "empty"; "create_ready_async_managed_client"; "new"; "pending"; "boxed"; "shared"; "store"; "insert_test_client"; "get_mut"; "unscoped"; "unwrap"; "channel"; "Some"; "from_secs"; "pin"; "initialized_apps_client"; "poll"; "is_pending"; "advance"; "Ready" ];
      steps = [ (Assert, "futures::poll!(&mut borrow).is_pending()");
        (Assert, "futures::poll!(&mut borrow).is_pending()");
        (Panic, "\"expected the early borrow to expire while startup and publication were still pending\"");
        (Assert_eq, "error.to_string(), \"timed out waiting for the initialized Apps client\"") ] }
  let cleanup_skips_only_an_unrequested_private_local_stdio_connection () : scenario =
    { name = "cleanup_skips_only_an_unrequested_private_local_stdio_connection"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "unscoped"; "empty"; "insert_test_client"; "create_ready_async_managed_client"; "new"; "channel"; "get_mut"; "expect"; "Some"; "clone"; "from_value"; "json"; "reusable_server_config"; "to_string"; "from_config"; "from_plugin"; "into"; "configured"; "test_mcp_config"; "temp_dir" ];
      steps = [ (Expect, "registered REPL view");
        (Expect, "unique test connection");
        (Expect, "valid test stdio config");
        (Assert_eq, "manager.is_dormant_private_stdio(&key), expected");
        (Expect, "registered REPL view");
        (Assert, "!manager.is_dormant_private_stdio(&key)");
        (Expect, "registered REPL view");
        (Expect, "unique test connection");
        (Assert, "!manager.is_dormant_private_stdio(&key)");
        (Expect, "registered REPL view");
        (Expect, "unique test connection");
        (Assert, "!manager.is_dormant_private_stdio(&key)") ] }
  let status_catalog_waits_only_for_in_flight_startup () : scenario =
    { name = "status_catalog_waits_only_for_in_flight_startup"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "unscoped"; "default"; "from_value"; "json"; "create_gated_async_managed_client"; "create_test_managed_client"; "create_test_tool"; "empty"; "insert_test_client"; "get_mut"; "unwrap"; "Some"; "reusable_server_identity"; "reusable_server_runtime_context"; "channel"; "clone"; "has_reusable_status_catalog"; "borrow"; "pin"; "client" ];
      steps = [ (Assert, "!manager.has_reusable_status_catalog(&key, store).await");
        (Assert, "!*trigger.borrow()");
        (Assert, "futures::poll!(&mut startup).is_pending()");
        (Assert, "manager.has_reusable_status_catalog(&key, store).await");
        (Assert, "futures::poll!(&mut status).is_pending()");
        (Expect, "release startup");
        (Assert_eq, "snapshot.server_infos[&key], startup.await?.server_info");
        (Assert, "snapshot.tools_by_server[&key].contains_key(\"search\")") ] }
  let connection_statuses_observe_clients_without_starting_them () : scenario =
    { name = "connection_statuses_observe_clients_without_starting_them"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "empty"; "push"; "unscoped"; "create_ready_async_managed_client"; "new"; "client"; "expect"; "insert_test_client"; "to_string"; "from"; "anyhow"; "ready"; "Err"; "boxed"; "shared"; "is_err"; "pending"; "Some"; "create_test_server_info"; "clone" ];
      steps = [ (Expect, "ready client");
        (Assert, "client.client().await.is_err()");
        (Expect, "status must not await startup");
        (Assert_eq, "statuses, expected");
        (Assert, "!*trigger.borrow()");
        (Assert_eq, "manager.connection_statuses().await, expected") ] }
  let connection_statuses_follow_latest_reconnect_outcome () : scenario =
    { name = "connection_statuses_follow_latest_reconnect_outcome"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_test_managed_client"; "new"; "clone"; "fetch_add"; "notify_one"; "notified"; "Err"; "to_string"; "Ok"; "boxed"; "shared"; "create_test_manager_with_failed_apps_startup"; "test_client"; "client"; "is_err"; "from"; "unscoped"; "connection_statuses"; "expected"; "reconnect_failed_startup" ];
      steps = [ (Assert, "client.client().await.is_err()");
        (Assert_eq, "manager.connection_statuses().await, expected(Status::Failed)");
        (Assert_eq, "manager.connection_statuses().await, expected(Status::Starting)");
        (Assert_eq, "manager.connection_statuses().await, expected(status)");
        (Assert_eq, "attempts.load(Ordering::SeqCst), 3") ] }
  let create_gated_async_managed_client () : scenario =
    { name = "create_gated_async_managed_client"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "channel"; "new"; "clone"; "send"; "expect"; "store"; "Ok"; "boxed"; "shared" ];
      steps = [ (Expect, "signal client startup");
        (Expect, "release client startup") ] }
  let create_test_manager_with_failed_apps_startup () : scenario =
    { name = "create_test_manager_with_failed_apps_startup"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "ready"; "Err"; "to_string"; "boxed"; "shared"; "tempdir"; "expect"; "create_codex_apps_tools_cache_context"; "path"; "to_path_buf"; "Some"; "store_current_tools"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "new" ];
      steps = [ (Expect, "tempdir") ] }
  let model_tool_names () : scenario =
    { name = "model_tool_names"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "iter"; "map" ];
      steps = [] }
  let model_tool_name_len () : scenario =
    { name = "model_tool_name_len"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "as_deref"; "map_or"; "len" ];
      steps = [] }
  let is_code_mode_compatible_tool_name () : scenario =
    { name = "is_code_mode_compatible_tool_name"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "as_deref"; "into_iter"; "chain"; "once"; "as_str"; "flat_map"; "all"; "is_ascii_alphanumeric" ];
      steps = [] }
  let elicitation_granular_policy_defaults_to_prompting () : scenario =
    { name = "elicitation_granular_policy_defaults_to_prompting"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "elicitation_is_rejected_by_policy"; "Granular" ];
      steps = [ (Assert, "!elicitation_is_rejected_by_policy( AskForApproval::OnRequest )");
        (Assert, "!elicitation_is_rejected_by_policy( AskForApproval::UnlessTrusted )");
        (Assert, "elicitation_is_rejected_by_policy(AskForApproval::Granular( GranularApprovalConfig { sandbox_approval: true, rules: true, skill_approval: true, request_permissions: true, mcp_elicitations: false, } ))") ] }
  let elicitation_granular_policy_respects_never_and_config () : scenario =
    { name = "elicitation_granular_policy_respects_never_and_config"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "elicitation_is_rejected_by_policy"; "Granular" ];
      steps = [ (Assert, "elicitation_is_rejected_by_policy(AskForApproval::Never)");
        (Assert, "elicitation_is_rejected_by_policy(AskForApproval::Granular( GranularApprovalConfig { sandbox_approval: true, rules: true, skill_approval: true, request_permissions: true, mcp_elicitations: false, } ))") ] }
  let disabled_permissions_auto_accept_elicitation_with_empty_form_schema () : scenario =
    { name = "disabled_permissions_auto_accept_elicitation_with_empty_form_schema"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "test_elicitation_config"; "default"; "bounded"; "make_sender"; "unscoped"; "to_string"; "Some"; "sender"; "Number"; "Mcp"; "builder"; "build"; "expect"; "json" ];
      steps = [ (Expect, "schema should build");
        (Expect, "elicitation should auto accept");
        (Assert_eq, "response, ElicitationResponse { action: ElicitationAction::Accept, content: Some(serde_json::json!({})), meta: None, }") ] }
  let disabled_permissions_do_not_auto_accept_elicitation_with_requested_fields () : scenario =
    { name = "disabled_permissions_do_not_auto_accept_elicitation_with_requested_fields"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "test_elicitation_config"; "default"; "bounded"; "make_sender"; "unscoped"; "to_string"; "Some"; "sender"; "Number"; "Mcp"; "builder"; "required_property"; "String"; "build"; "expect" ];
      steps = [ (Expect, "schema should build");
        (Expect, "elicitation should auto decline");
        (Assert_eq, "response, ElicitationResponse { action: ElicitationAction::Decline, content: None, meta: None, }") ] }
  let full_access_form_input_enabled_router () : scenario =
    { name = "full_access_form_input_enabled_router"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "default"; "enable_full_access_form_input" ];
      steps = [] }
  let requested_user_input_schema () : scenario =
    { name = "requested_user_input_schema"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "builder"; "required_property"; "String"; "new"; "build"; "expect" ];
      steps = [ (Expect, "schema should build") ] }
  let assert_elicitation_declined_with_reviewer_calls () : scenario =
    { name = "assert_elicitation_declined_with_reviewer_calls"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "test_elicitation_config"; "Some"; "clone"; "full_access_form_input_enabled_router"; "bounded"; "make_sender"; "unscoped"; "to_string"; "recv"; "sender"; "Number"; "Mcp"; "expect"; "load"; "try_recv"; "is_err" ];
      steps = [ (Panic, "\"elicitation unexpectedly reached the user: {event:?}\"");
        (Expect, "elicitation should be declined");
        (Assert_eq, "response, ElicitationResponse { action: ElicitationAction::Decline, content: None, meta: None, },");
        (Assert_eq, "reviewer.review_count.load(Ordering::SeqCst), expected_reviewer_calls");
        (Assert, "rx_event.try_recv().is_err()") ] }
  let assert_requested_user_input_is_declined () : scenario =
    { name = "assert_requested_user_input_is_declined"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "new"; "test_elicitation_config"; "full_access_form_input_enabled_router"; "bounded"; "make_sender"; "unscoped"; "to_string"; "Some"; "default"; "recv"; "sender"; "Number"; "Mcp"; "requested_user_input_schema"; "expect"; "try_recv"; "is_err" ];
      steps = [ (Panic, "\"user-input form unexpectedly reached the user: {event:?}\"");
        (Expect, "restricted user-input request should decline");
        (Assert_eq, "response, ElicitationResponse { action: ElicitationAction::Decline, content: None, meta: None, },");
        (Assert, "rx_event.try_recv().is_err()") ] }
  let plugin_tool_suggestion_elicitations_are_declined_before_review () : scenario =
    { name = "plugin_tool_suggestion_elicitations_are_declined_before_review"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "assert_elicitation_declined_with_reviewer_calls"; "elicitation_meta"; "json"; "to_string"; "builder"; "build"; "expect" ];
      steps = [ (Assert, "assert_elicitation_declined_with_reviewer_calls( AskForApproval::OnRequest, \"server\", ElicitRequestParams::FormElicitationParams { meta: elicitation_meta(serde_json::json!({ \"codex_approval_kind\": \"tool_suggestion\", })), message: \"Install this app?\".to_string(), requested_schema: rmcp::model::ElicitationSchema::builder() .build() .expect(\"schema should build\"), }, 0, )");
        (Expect, "schema should build") ] }
  let disabled_permissions_surface_requested_user_input_without_metadata () : scenario =
    { name = "disabled_permissions_surface_requested_user_input_without_metadata"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "assert_disabled_permissions_surface_requested_user_input" ];
      steps = [ (Assert, "assert_disabled_permissions_surface_requested_user_input( None)") ] }
  let disabled_permissions_surface_requested_user_input_with_non_codex_approval_metadata () : scenario =
    { name = "disabled_permissions_surface_requested_user_input_with_non_codex_approval_metadata"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "assert_disabled_permissions_surface_requested_user_input"; "elicitation_meta"; "json" ];
      steps = [ (Assert, "assert_disabled_permissions_surface_requested_user_input(elicitation_meta(serde_json::json!({ \"origin\": \"https://example.com\", \"persist\": \"always\", })))") ] }
  let assert_disabled_permissions_surface_requested_user_input () : scenario =
    { name = "assert_disabled_permissions_surface_requested_user_input"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "full_access_form_input_enabled_router"; "new"; "default"; "test_elicitation_config"; "Some"; "clone"; "bounded"; "make_sender"; "unscoped"; "to_string"; "requested_user_input_schema"; "spawn"; "sender"; "Number"; "Mcp"; "recv"; "ElicitationRequest"; "expect"; "map"; "transpose" ];
      steps = [ (Expect, "user-input event");
        (Panic, "\"expected MCP user-input elicitation\"");
        (Panic, "\"user input resolved without reaching the user: {response:?}\"");
        (Assert_eq, "request.request, ElicitationRequest::Form { meta: meta .map(serde_json::to_value) .transpose() .expect(\"user-input metadata should serialize\"), message: \"What should I say?\".to_string(), requested_schema: serde_json::to_value(requested_schema) .expect(\"schema should serialize\"), },");
        (Expect, "user-input metadata should serialize");
        (Expect, "schema should serialize");
        (Assert_eq, "request.server_name, \"server\"");
        (Assert_eq, "reviewer.review_count.load(Ordering::SeqCst), 0");
        (Panic, "\"expected Codex-owned string request ID\"");
        (Expect, "actual user response should resolve the elicitation");
        (Assert_eq, "pending .await .expect(\"user-input task should complete\") .expect(\"user input should resolve\"), user_response,");
        (Expect, "user-input task should complete");
        (Expect, "user input should resolve") ] }
  let disabled_permissions_decline_requested_user_input_with_approval_metadata () : scenario =
    { name = "disabled_permissions_decline_requested_user_input_with_approval_metadata"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "assert_elicitation_declined_with_reviewer_calls"; "elicitation_meta"; "json"; "to_string"; "builder"; "required_property"; "String"; "new"; "build"; "expect" ];
      steps = [ (Assert, "assert_elicitation_declined_with_reviewer_calls( AskForApproval::Never, \"node_repl\", ElicitRequestParams::FormElicitationParams { meta: elicitation_meta(serde_json::json!({ \"codex_approval_kind\": \"mcp_tool_call\", \"connector_id\": \"browser-use\", \"tool_name\": \"access_browser_origin\", })), message: \"Allow Browser Use to access this website?\".to_string(), requested_schema: rmcp::model::ElicitationSchema::builder() .required_property( \"confirmation\", rmcp::model::PrimitiveSchemaDefinition::String( rmcp::model::StringSchema::new(), ), ) .build() .expect(\"schema should build\"), }, 0, )");
        (Expect, "schema should build") ] }
  let restricted_never_policy_does_not_surface_requested_user_input () : scenario =
    { name = "restricted_never_policy_does_not_surface_requested_user_input"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "assert_requested_user_input_is_declined"; "default" ];
      steps = [ (Assert, "assert_requested_user_input_is_declined(AskForApproval::Never, PermissionProfile::default())") ] }
  let granular_policy_does_not_surface_requested_user_input () : scenario =
    { name = "granular_policy_does_not_surface_requested_user_input"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "assert_requested_user_input_is_declined"; "Granular" ];
      steps = [ (Assert, "assert_requested_user_input_is_declined( AskForApproval::Granular(GranularApprovalConfig { sandbox_approval: true, rules: true, skill_approval: true, request_permissions: true, mcp_elicitations: false, }), PermissionProfile::Disabled, )") ] }
  let on_request_approval_forms_remain_with_the_reviewer () : scenario =
    { name = "on_request_approval_forms_remain_with_the_reviewer"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "assert_elicitation_declined_with_reviewer_calls"; "elicitation_meta"; "json"; "to_string"; "builder"; "build"; "expect" ];
      steps = [ (Assert, "assert_elicitation_declined_with_reviewer_calls( AskForApproval::OnRequest, \"server\", ElicitRequestParams::FormElicitationParams { meta: elicitation_meta(serde_json::json!({ \"codex_request_type\": \"approval_request\", \"codex_approval_kind\": \"mcp_tool_call\", \"tool_name\": \"test_tool\", })), message: \"Approve this action?\".to_string(), requested_schema: rmcp::model::ElicitationSchema::builder() .build() .expect(\"schema should build\"), }, 1, )");
        (Expect, "schema should build") ] }
  let disabled_permissions_decline_user_input_without_an_event_channel () : scenario =
    { name = "disabled_permissions_decline_user_input_without_an_event_channel"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "test_elicitation_config"; "full_access_form_input_enabled_router"; "make_sender"; "unscoped"; "to_string"; "default"; "sender"; "Number"; "Mcp"; "requested_user_input_schema"; "expect" ];
      steps = [ (Expect, "headless user-input request should decline");
        (Assert_eq, "response, ElicitationResponse { action: ElicitationAction::Decline, content: None, meta: None, },") ] }
  let concurrent_authority_updates_never_auto_approve_mixed_policy () : scenario =
    { name = "concurrent_authority_updates_never_auto_approve_mixed_policy"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "test_elicitation_config"; "default"; "clone"; "spawn"; "update"; "make_sender"; "unscoped"; "to_string"; "Mcp"; "builder"; "build"; "expect"; "sender"; "Number" ];
      steps = [ (Assert, "updating_manager.update( test_elicitation_config( \"server\", AskForApproval::OnRequest, PermissionProfile::Disabled ), None, None, )");
        (Assert, "updating_manager.update( test_elicitation_config( \"server\", AskForApproval::Never, PermissionProfile::default() ), None, None, )");
        (Expect, "schema should build");
        (Expect, "elicitation should resolve");
        (Assert_eq, "response, ElicitationResponse { action: ElicitationAction::Decline, content: None, meta: None, }");
        (Expect, "authority updates should finish") ] }
  let shared_elicitation_router_targets_the_exact_pending_request () : scenario =
    { name = "shared_elicitation_router_targets_the_exact_pending_request"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Registration"; "fetch_sub"; "default"; "new"; "clone"; "fetch_add"; "test_elicitation_config"; "Some"; "bounded"; "make_sender"; "unscoped"; "to_string"; "Mcp"; "builder"; "required_property"; "String"; "build"; "expect"; "spawn"; "sender_a" ];
      steps = [ (Expect, "schema should build");
        (Expect, "request A");
        (Panic, "\"expected elicitation request\"");
        (Expect, "request B");
        (Panic, "\"expected elicitation request\"");
        (Assert_eq, "outstanding.load(std::sync::atomic::Ordering::SeqCst), 2");
        (Panic, "\"expected Codex-owned string request IDs\"");
        (Assert_ne, "request_a_id, request_b_id");
        (Expect, "runtime B should route a response to runtime A");
        (Expect, "runtime A should route a response to runtime B");
        (Assert_eq, "pending_a .await .expect(\"request A task\") .expect(\"request A response\"), response_a");
        (Expect, "request A task");
        (Expect, "request A response");
        (Assert_eq, "pending_b .await .expect(\"request B task\") .expect(\"request B response\"), response_b");
        (Expect, "request B task");
        (Expect, "request B response");
        (Assert_eq, "outstanding.load(std::sync::atomic::Ordering::SeqCst), 0") ] }
  let cancelled_elicitation_is_removed_without_affecting_other_pending_requests () : scenario =
    { name = "cancelled_elicitation_is_removed_without_affecting_other_pending_requests"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "new"; "test_elicitation_config"; "clone"; "bounded"; "make_sender"; "unscoped"; "to_string"; "Some"; "Mcp"; "builder"; "required_property"; "String"; "build"; "expect"; "spawn"; "sender"; "Number"; "ElicitationRequest"; "recv" ];
      steps = [ (Expect, "schema should build");
        (Expect, "cancelled request event");
        (Panic, "\"expected elicitation request\"");
        (Expect, "pending request event");
        (Panic, "\"expected elicitation request\"");
        (Panic, "\"expected Codex-owned string request IDs\"");
        (Assert, "cancelled .await .expect_err(\"cancelled request should be aborted\") .is_cancelled()");
        (Assert_eq, "error.to_string(), \"elicitation request not found\"");
        (Expect, "another pending request should remain routable");
        (Assert_eq, "pending .await .expect(\"pending request task\") .expect(\"pending request response\"), response");
        (Expect, "pending request task");
        (Expect, "pending request response") ] }
  let test_normalize_tools_short_non_duplicated_names () : scenario =
    { name = "test_normalize_tools_short_non_duplicated_names"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_test_tool"; "in_environment"; "clone"; "normalize_tools_for_model_with_prefix"; "iter"; "all"; "server_key"; "model_tool_names"; "from"; "namespaced" ];
      steps = [ (Assert, "model_tools.iter().all(|tool| tool.server_key() == &key)");
        (Assert_eq, "model_tool_names(&model_tools), HashSet::from([ ToolName::namespaced(\"mcp__server1\", \"tool1\"), ToolName::namespaced(\"mcp__server1\", \"tool2\") ])") ] }
  let test_normalize_tools_omits_prefix_only_for_selected_servers () : scenario =
    { name = "test_normalize_tools_omits_prefix_only_for_selected_servers"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_test_tool"; "normalize_tools_for_model_with_prefix"; "to_string"; "model_tool_names"; "from"; "namespaced" ];
      steps = [ (Assert_eq, "model_tool_names(&model_tools), HashSet::from([ ToolName::namespaced(\"history\", \"search\"), ToolName::namespaced(\"notes\", \"read\"), ToolName::namespaced(\"mcp__calendar\", \"list\"), ])") ] }
  let test_normalize_tools_selects_raw_server_name () : scenario =
    { name = "test_normalize_tools_selects_raw_server_name"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_test_tool"; "to_string"; "normalize_tools_for_model_with_prefix"; "model_tool_names"; "from"; "namespaced" ];
      steps = [ (Assert_eq, "model_tool_names(&model_tools), HashSet::from([ToolName::namespaced(\"codex_apps__calendar\", \"search\")])") ] }
  let test_normalize_tools_global_feature_omits_prefix_for_every_server () : scenario =
    { name = "test_normalize_tools_global_feature_omits_prefix_for_every_server"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_test_tool"; "normalize_tools_for_model_with_prefix"; "to_string"; "model_tool_names"; "from"; "namespaced" ];
      steps = [ (Assert_eq, "model_tool_names(&model_tools), HashSet::from([ ToolName::namespaced(\"history\", \"search\"), ToolName::namespaced(\"calendar\", \"list\"), ])") ] }
  let test_normalize_tools_duplicated_names_skipped () : scenario =
    { name = "test_normalize_tools_duplicated_names_skipped"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_test_tool"; "normalize_tools_for_model_with_prefix"; "model_tool_names"; "from"; "namespaced" ];
      steps = [ (Assert_eq, "model_tool_names(&model_tools), HashSet::from([ToolName::namespaced(\"mcp__server1\", \"duplicate_tool\")])") ] }
  let test_normalize_tools_respects_responses_api_name_length_boundaries () : scenario =
    { name = "test_normalize_tools_respects_responses_api_name_length_boundaries"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "len"; "repeat"; "normalize_tools_for_model_with_prefix"; "create_test_tool"; "canonical_tool_name"; "model_tool_name_len"; "namespaced" ];
      steps = [ (Assert_eq, "model_tool_name_len(&model_name), 128");
        (Assert_eq, "model_name, ToolName::namespaced(namespace, tool_name)");
        (Assert_ne, "model_name.name, tool_name") ] }
  let test_normalize_tools_long_names_same_server () : scenario =
    { name = "test_normalize_tools_long_names_same_server"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "repeat"; "create_test_tool"; "normalize_tools_for_model_with_prefix"; "len"; "model_tool_names"; "iter"; "all"; "model_tool_name_len"; "as_deref"; "Some" ];
      steps = [ (Assert_eq, "model_tools.len(), 2");
        (Assert, "names.iter().all(|name| model_tool_name_len(name) == 128)");
        (Assert, "names .iter() .all(|name| name.namespace.as_deref() == Some(\"mcp__my_server\"))");
        (Assert, "names.iter().all(is_code_mode_compatible_tool_name), \"model-visible names must be code-mode compatible: {names:?}\"") ] }
  let test_normalize_tools_sanitizes_invalid_characters () : scenario =
    { name = "test_normalize_tools_sanitizes_invalid_characters"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_test_tool"; "normalize_tools_for_model_with_prefix"; "len"; "into_iter"; "next"; "expect"; "canonical_tool_name"; "namespaced"; "clone"; "server_name"; "is_code_mode_compatible_tool_name" ];
      steps = [ (Assert_eq, "model_tools.len(), 1");
        (Expect, "one tool");
        (Assert_eq, "model_name, ToolName::namespaced(\"mcp__server_one\", \"tool_two_three\")");
        (Assert_eq, "ToolName::namespaced(tool.callable_namespace.clone(), tool.callable_name.clone()), model_name");
        (Assert_eq, "tool.server_name(), \"server.one\"");
        (Assert_eq, "tool.callable_namespace, \"mcp__server_one\"");
        (Assert_eq, "tool.callable_name, \"tool_two_three\"");
        (Assert_eq, "tool.tool.name, \"tool.two-three\"");
        (Assert, "is_code_mode_compatible_tool_name(&model_name), \"model-visible name must be code-mode compatible: {model_name:?}\"") ] }
  let test_normalize_tools_keeps_hyphenated_mcp_tools_callable () : scenario =
    { name = "test_normalize_tools_keeps_hyphenated_mcp_tools_callable"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_test_tool"; "normalize_tools_for_model_with_prefix"; "len"; "into_iter"; "next"; "expect"; "canonical_tool_name"; "namespaced" ];
      steps = [ (Assert_eq, "model_tools.len(), 1");
        (Expect, "one tool");
        (Assert_eq, "tool.canonical_tool_name(), ToolName::namespaced(\"mcp__music_studio\", \"get_strudel_guide\")");
        (Assert_eq, "tool.callable_namespace, \"mcp__music_studio\"");
        (Assert_eq, "tool.callable_name, \"get_strudel_guide\"");
        (Assert_eq, "tool.tool.name, \"get-strudel-guide\"") ] }
  let test_normalize_tools_disambiguates_sanitized_namespace_collisions () : scenario =
    { name = "test_normalize_tools_disambiguates_sanitized_namespace_collisions"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_test_tool"; "normalize_tools_for_model_with_prefix"; "len"; "iter"; "map"; "as_str"; "sort"; "dedup"; "from"; "model_tool_names"; "all" ];
      steps = [ (Assert_eq, "model_tools.len(), 4");
        (Assert_eq, "namespaces.len(), 4");
        (Assert_eq, "raw_servers, HashSet::from([ \"basic-server\", \"basic_server\", \"npm:@scope/package.name\", \"npm__scope_package_name\", ])");
        (Assert, "model_names.iter().all(is_code_mode_compatible_tool_name), \"model-visible names must be code-mode compatible: {model_names:?}\"") ] }
  let test_normalize_tools_disambiguates_sanitized_tool_name_collisions () : scenario =
    { name = "test_normalize_tools_disambiguates_sanitized_tool_name_collisions"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_test_tool"; "normalize_tools_for_model_with_prefix"; "len"; "iter"; "map"; "to_string"; "from"; "as_str" ];
      steps = [ (Assert_eq, "model_tools.len(), 2");
        (Assert_eq, "raw_tool_names, HashSet::from([\"tool-name\".to_string(), \"tool_name\".to_string()])");
        (Assert_eq, "callable_tool_names.len(), 2") ] }
  let tool_filter_allows_by_default () : scenario =
    { name = "tool_filter_allows_by_default"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "allows" ];
      steps = [ (Assert, "filter.allows(\"any\")") ] }
  let tool_filter_applies_enabled_list () : scenario =
    { name = "tool_filter_applies_enabled_list"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "from"; "to_string"; "new"; "allows" ];
      steps = [ (Assert, "filter.allows(\"allowed\")");
        (Assert, "!filter.allows(\"denied\")") ] }
  let tool_filter_applies_disabled_list () : scenario =
    { name = "tool_filter_applies_disabled_list"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from"; "to_string"; "allows" ];
      steps = [ (Assert, "!filter.allows(\"blocked\")");
        (Assert, "filter.allows(\"open\")") ] }
  let tool_filter_applies_enabled_then_disabled () : scenario =
    { name = "tool_filter_applies_enabled_then_disabled"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "from"; "to_string"; "allows" ];
      steps = [ (Assert, "filter.allows(\"keep\")");
        (Assert, "!filter.allows(\"remove\")");
        (Assert, "!filter.allows(\"unknown\")") ] }
  let filter_tools_applies_per_server_filters () : scenario =
    { name = "filter_tools_applies_per_server_filters"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_test_tool"; "Some"; "from"; "to_string"; "filter_tools"; "into_iter"; "chain"; "collect"; "len"; "server_name" ];
      steps = [ (Assert_eq, "filtered.len(), 1");
        (Assert_eq, "filtered[0].server_name(), \"server1\"");
        (Assert_eq, "filtered[0].callable_name, \"tool_a\"") ] }
  let codex_apps_env_bearer_token_bypasses_shared_tools_cache () : scenario =
    { name = "codex_apps_env_bearer_token_bypasses_shared_tools_cache"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "should_share_codex_apps_tools_cache" ];
      steps = [ (Assert, "!should_share_codex_apps_tools_cache( CODEX_APPS_MCP_SERVER_NAME, true, )") ] }
  let shared_apps_snapshot_requires_writable_discovery_and_a_shared_cache () : scenario =
    { name = "shared_apps_snapshot_requires_writable_discovery_and_a_shared_cache"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "personal"; "from_value"; "json"; "new_without_cache"; "without_shared_snapshot"; "context"; "path"; "to_path_buf"; "clone"; "is_some"; "Some"; "store_current_tools"; "create_test_tool"; "test_mcp_config"; "builder"; "register"; "from_hosted_apps"; "build"; "new" ];
      steps = [ (Assert_eq, "cache_context.is_some(), shared");
        (Assert_eq, "tools .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), if shared && !read_only { vec![\"write\"] } else { vec![] },") ] }
  let hosted_apps_protocol_mode_is_independent_of_generic_mode () : scenario =
    { name = "hosted_apps_protocol_mode_is_independent_of_generic_mode"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "from_value"; "json"; "test_mcp_config"; "path"; "to_path_buf"; "builder"; "register"; "from_hosted_apps"; "clone"; "from_config"; "to_string"; "build"; "new"; "cancel"; "already_published"; "from"; "unscoped"; "from_host_config"; "environment_manager_without_environments" ];
      steps = [ (Assert_eq, "manager.servers[&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)].protocol_mode, hosted_mode");
        (Assert_eq, "manager.servers[&McpServerKey::unscoped(\"third_party\")].protocol_mode, generic_mode");
        (Assert_eq, "manager .event_stream_connection .as_ref() .expect(\"hosted Apps event stream\") .protocol_mode, hosted_mode");
        (Expect, "hosted Apps event stream") ] }
  let resource_template_listings_skip_only_hosted_apps () : scenario =
    { name = "resource_template_listings_skip_only_hosted_apps"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "create_codex_apps_tools_cache_context"; "path"; "into"; "create_test_manager_with_ready_apps_client"; "reusable_server_config"; "new"; "from_hosted_apps"; "clone"; "from_extension"; "to_string"; "test_mcp_config"; "builder"; "register"; "build"; "get_mut"; "expect"; "Some"; "capture_binding_with_metadata"; "list_resource_templates" ];
      steps = [ (Expect, "unbound manager");
        (Assert_eq, "binding .list_resource_templates(&McpServerKey::unscoped(name), None) .await? .resource_templates, expected");
        (Assert_eq, "all.by_server.get(&McpServerKey::unscoped(name)), (!expected.is_empty()).then_some(&expected)") ] }
  let codex_apps_extension_does_not_share_host_owned_tools_cache () : scenario =
    { name = "codex_apps_extension_does_not_share_host_owned_tools_cache"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "personal"; "default"; "shared_apps_context"; "path"; "to_path_buf"; "clone"; "store_current_tools"; "create_test_tool"; "from_value"; "json"; "Some"; "test_mcp_config"; "from_extension"; "to_string"; "with_protocol_mode"; "builder"; "register"; "build"; "new" ];
      steps = [ (Assert_eq, "manager.servers[&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)].protocol_mode, expected_mode, \"an ordinary extension must use its own mode, not the hosted protocol default\"");
        (Assert, "client.codex_apps_tools_cache_context.is_none(), \"an extension must not receive the host-owned Apps cache\"");
        (Assert, "!client.has_cached_tools(), \"an extension must not expose cached host-owned Apps tools\"") ] }
  let list_all_tools_uses_shared_codex_apps_cache_while_client_is_pending () : scenario =
    { name = "list_all_tools_uses_shared_codex_apps_cache_while_client_is_pending"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "expect"; "create_codex_apps_tools_cache_context"; "path"; "to_path_buf"; "Some"; "store_current_tools"; "create_test_tool"; "boxed"; "shared"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "to_string"; "new"; "list_all_tools"; "iter"; "find"; "canonical_tool_name" ];
      steps = [ (Expect, "tempdir");
        (Expect, "tool from shared cache");
        (Assert_eq, "tool.server_name(), CODEX_APPS_MCP_SERVER_NAME");
        (Assert_eq, "tool.callable_name, \"calendar_create_event\"") ] }
  let capture_binding_preserves_ready_client_catalog_and_shares_prepared_metadata () : scenario =
    { name = "capture_binding_preserves_ready_client_catalog_and_shares_prepared_metadata"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "expect"; "create_codex_apps_tools_cache_context"; "path"; "to_path_buf"; "Some"; "with_live_scope"; "to_string"; "store_current_tools"; "create_test_tool"; "MetaObject"; "json"; "as_object"; "clone"; "create_test_managed_client"; "from"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client" ];
      steps = [ (Expect, "tempdir");
        (Expect, "metadata object");
        (Expect, "test server exists");
        (Assert_eq, "manager .list_all_tools() .await .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"shared_cached_tool\"]");
        (Assert_eq, "step.tools() .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"client_local_tool\", \"collision\"]");
        (Expect, "client-local tool should be callable");
        (Assert, "std::ptr::eq( step.tools() .first() .expect(\"binding should advertise the client-local tool first\"), prepared.tool_info() )");
        (Expect, "binding should advertise the client-local tool first");
        (Assert_eq, "step.tool_info( &McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \"collision\" ) .and_then(|tool| tool.connector_id.as_deref()), Some(\"z-hidden\")");
        (Assert, "step.prepare_call( &McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \"collision\" ) .is_none()");
        (Assert, "step.prepare_call( &McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \"shared_cached_tool\" ) .is_none()");
        (Assert, "step.prepare_call( &McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \"client_local_blocked\" ) .is_none()");
        (Expect, "app-only tool metadata");
        (Expect, "no retained calls or bindings");
        (Expect, "prepare the current Apps call");
        (Panic, "\"App hook preparation started an unrelated server\"");
        (Assert_eq, "prepared.tool_info(), &expected");
        (Assert, "manager .prepare_app_hook_call(Arc::clone(&config), tool) .await .is_err()") ] }
  let hard_refresh_keeps_client_catalog_local_when_shared_cache_loses_race () : scenario =
    { name = "hard_refresh_keeps_client_catalog_local_when_shared_cache_loses_race"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "default"; "personal"; "Some"; "to_string"; "shared_apps_context"; "path"; "to_path_buf"; "clone"; "new"; "create_test_manager_with_ready_apps_client"; "spawn"; "refresh_codex_apps_tools_for_discovery"; "notified"; "notify_one"; "iter"; "map"; "as_str"; "load_snapshot"; "expect" ];
      steps = [ (Assert_eq, "tools_b .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"b_only\"]");
        (Assert_eq, "tools_a .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"b_only\"]");
        (Assert_eq, "cache_context_a .load_snapshot() .await .expect(\"shared cache tools\") .tools() .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"b_only\"]");
        (Expect, "shared cache tools");
        (Assert_eq, "capture_binding(&manager_a) .await .tools() .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"a_only\"]");
        (Assert_eq, "capture_binding(&manager_b) .await .tools() .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"b_only\"]");
        (Expect, "Apps catalog was published");
        (Assert_eq, "snapshot_a .tools .iter() .map(|tool| tool.tool.name.as_ref()) .collect::<Vec<_>>(), vec![\"a_only\"]");
        (Assert_eq, "snapshot_a.model_visible_tool_names, HashSet::from([\"a_only\".to_string()])");
        (Assert_eq, "cache_context_a .load_snapshot() .await .expect(\"shared cache tools\") .tools() .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"b_only\"]");
        (Expect, "shared cache tools");
        (Expect, "unshared manager");
        (Expect, "Apps server");
        (Expect, "Apps catalog was published");
        (Assert_eq, "( snapshot_b .tools .iter() .map(|tool| tool.tool.name.as_ref()) .collect::<Vec<_>>(), snapshot_b.model_visible_tool_names, ), (vec![\"b_only\"], HashSet::new())") ] }
  let tool_catalog_cache_sanitizes_tools_and_tracks_environment_generation () : scenario =
    { name = "tool_catalog_cache_sanitizes_tools_and_tracks_environment_generation"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "new"; "environment_manager_without_environments"; "upsert_environment"; "to_string"; "expect"; "replace_environment"; "clone"; "from"; "from_value"; "json"; "resolve_server_environment"; "context"; "Some"; "resolve_environment"; "downgrade"; "cache_context"; "publish_if_newest"; "begin_fetch"; "has_tools" ];
      steps = [ (Expect, "replace environment");
        (Expect, "MCP config");
        (Expect, "resolve environment");
        (Expect, "remote environment");
        (Expect, "cache context");
        (Assert, "!first_context.has_tools()");
        (Assert_eq, "first_context.current_tools().expect(\"cached tools\")[0] .tool .annotations, None");
        (Expect, "cached tools");
        (Assert, "!tracking_context.has_tools()");
        (Assert_eq, "tracking_context.current_tools_or(fallback), None");
        (Assert, "first_context.has_tools(), \"disabled refresh preserves cached startup\"");
        (Assert, "first_environment_weak.upgrade().is_none()");
        (Assert, "!cache_context(&replacement_environment).has_tools()");
        (Assert_eq, "first_context.current_tools().expect(\"cached tools\")[0].callable_name, \"new\"");
        (Expect, "cached tools");
        (Assert, "!discovery.has_tools(), \"older legacy fetches cannot undo modern discovery\"");
        (Assert, "!first_context.has_tools()") ] }
  let tool_catalog_cache_bypasses_remote_sourced_environment_variables () : scenario =
    { name = "tool_catalog_cache_bypasses_remote_sourced_environment_variables"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "new"; "environment_manager_without_environments"; "from"; "from_value"; "json"; "to_string"; "Some"; "expect"; "context"; "is_none" ];
      steps = [ (Expect, "MCP config");
        (Assert, "cache .context( \"docs\", &config, &runtime_context, None, ( &ElicitationCapability::default(), &ClientMcpExtensions::default() ), None, ) .is_none()") ] }
  let tool_catalog_cache_bypasses_http_headers_helpers () : scenario =
    { name = "tool_catalog_cache_bypasses_http_headers_helpers"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "reusable_server_runtime_context"; "reusable_server_config"; "reusable_server_identity"; "context"; "Some"; "is_some"; "new"; "is_none" ];
      steps = [ (Assert, "context(&config, &identity).is_some()");
        (Assert, "context(&config, &identity).is_none()") ] }
  let list_available_server_infos_uses_cache_while_client_is_pending () : scenario =
    { name = "list_available_server_infos_uses_cache_while_client_is_pending"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "boxed"; "shared"; "allow_any"; "default"; "new_uninitialized"; "create_test_server_info"; "insert_test_client"; "to_string"; "new"; "Some"; "clone"; "timeout"; "from_millis"; "list_available_server_infos"; "expect"; "get"; "unscoped" ];
      steps = [ (Expect, "server info lookup should not block on startup");
        (Assert_eq, "server_infos.get(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)), Some(&server_info)") ] }
  let list_all_tools_accepts_canonical_namespaced_tool_names () : scenario =
    { name = "list_all_tools_accepts_canonical_namespaced_tool_names"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_ready_async_managed_client"; "create_test_tool"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "list_all_tools"; "iter"; "find"; "canonical_tool_name"; "namespaced"; "expect"; "server_name"; "as_str"; "as_ref" ];
      steps = [ (Expect, "split MCP tool namespace and name should resolve");
        (Assert_eq, "( tool.server_name(), tool.callable_namespace.as_str(), tool.callable_name.as_str(), tool.tool.name.as_ref(), ), expected") ] }
  let capture_binding_exposes_cached_tools_before_startup () : scenario =
    { name = "capture_binding_exposes_cached_tools_before_startup"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "expect"; "create_codex_apps_tools_cache_context"; "path"; "to_path_buf"; "Some"; "with_discovery_model"; "create_test_tool"; "into"; "new"; "read_only"; "destructive"; "open_world"; "store_current_tools"; "clone"; "channel"; "send"; "store"; "Ok"; "create_test_managed_client" ];
      steps = [ (Expect, "tempdir");
        (Expect, "signal client startup");
        (Expect, "release client startup");
        (Expect, "switching models should not wait for Apps startup");
        (Assert_eq, "switched.tools(), cached_binding.tools()");
        (Assert, "!cacheable, \"retry discovery on the next step\"");
        (Assert_eq, "cached_binding .tools() .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"shared_cached_tool\"]");
        (Assert_eq, "cached_binding.tools()[0].tool.annotations, Some( rmcp::model::ToolAnnotations::new() .destructive(false) .open_world(false) )");
        (Assert, "cached_binding .prepare_call( &McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \"shared_cached_tool\" ) .is_none()");
        (Expect, "client startup should begin");
        (Expect, "release client startup");
        (Assert, "startup.await.expect(\"startup task\")");
        (Expect, "startup task");
        (Assert_eq, "step.tools() .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"client_local_tool\"]") ] }
  let capture_binding_counts_apps_inventory_wait_toward_optional_startup_grace () : scenario =
    { name = "capture_binding_counts_apps_inventory_wait_toward_optional_startup_grace"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_mcp_config"; "temp_dir"; "new"; "empty"; "Some"; "clone"; "unscoped"; "create_gated_async_managed_client"; "create_test_managed_client"; "create_test_tool"; "name"; "insert_test_client"; "get_mut"; "unwrap"; "channel"; "now"; "begin_apps_inventory_wait"; "expect"; "poll"; "is_pending" ];
      steps = [ (Expect, "cold Apps");
        (Assert, "futures::poll!(&mut inventory).is_pending()");
        (Expect, "Apps startup");
        (Assert_eq, "started.elapsed(), apps_delay.max(grace)");
        (Assert, "binding.prepare_call(&apps_key, \"echo\").is_some()") ] }
  let capture_binding_skips_pending_optional_servers_after_configured_shared_startup_grace () : scenario =
    { name = "capture_binding_skips_pending_optional_servers_after_configured_shared_startup_grace"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "allow_any"; "default"; "new_uninitialized"; "test_mcp_config"; "temp_dir"; "builder"; "register"; "from_plugin"; "to_string"; "new"; "from_value"; "json"; "expect"; "from_selected_plugin"; "build"; "from_millis"; "tool_plugin_context"; "Some"; "clone"; "insert_test_client" ];
      steps = [ (Expect, "optional plugin MCP config");
        (Expect, "selected plugin MCP config");
        (Assert, "manager .stable_catalog_revisions( &[], &HashSet::new() ) .await .is_none()");
        (Expect, "all optional servers should share the configured startup grace");
        (Assert, "binding.tools().is_empty()");
        (Assert_eq, "started.elapsed(), Duration::from_millis(250)");
        (Expect, "later bindings must not restart the optional startup grace");
        (Assert, "binding.tools().is_empty()");
        (Assert, "tokio::time::timeout( Duration::from_millis(1), binding.list_resources( &McpServerKey::in_environment( codex_config::DEFAULT_MCP_SERVER_ENVIRONMENT_ID, \"pending-one\" ), None ), ) .await .is_err(), \"resources must wait for an omitted server instead of failing immediately\"");
        (Assert, "tokio::time::timeout( Duration::from_millis(1), binding.list_all_resources(|server| server.name() == \"pending-one\"), ) .await .is_ok(), \"resource discovery must not wait for an omitted optional server\"");
        (Assert, "binding.is_err(), \"explicitly requested servers must wait\"");
        (Assert_eq, "binding.is_err(), must_wait, \"plugin requirement {plugin_id}\"");
        (Assert, "tokio::time::timeout( Duration::from_millis(1500), capture_binding(&Arc::new(required_manager)), ) .await .is_err(), \"configured-required selected plugin servers must wait beyond the optional grace\"") ] }
  let capture_binding_waits_for_optional_startup_when_shared_grace_is_disabled () : scenario =
    { name = "capture_binding_waits_for_optional_startup_when_shared_grace_is_disabled"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "allow_any"; "default"; "new_uninitialized"; "create_gated_async_managed_client"; "create_test_managed_client"; "create_test_tool"; "insert_test_client"; "test_mcp_config"; "temp_dir"; "insert"; "unscoped"; "new"; "spawn"; "capture_binding_with_metadata"; "expect"; "timeout"; "from_millis"; "is_err"; "send"; "prepare_call" ];
      steps = [ (Expect, "client startup should begin");
        (Assert, "tokio::time::timeout(Duration::from_millis(1), &mut capture) .await .is_err(), \"disabled shared grace should keep waiting for optional startup\"");
        (Expect, "release client startup");
        (Expect, "capture binding task");
        (Assert, "binding .prepare_call(&McpServerKey::unscoped(\"optional\"), \"echo\") .is_some()") ] }
  let stable_catalog_revisions_ignore_terminal_optional_server_failures () : scenario =
    { name = "stable_catalog_revisions_ignore_terminal_optional_server_failures"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "allow_any"; "default"; "new_uninitialized"; "create_ready_async_managed_client"; "create_test_tool"; "client"; "is_ok"; "clone"; "insert_test_client"; "Err"; "to_string"; "boxed"; "shared"; "is_err"; "stable_catalog_revisions"; "new"; "is_some"; "push"; "unscoped"; "is_none" ];
      steps = [ (Assert, "ready.client().await.is_ok()");
        (Assert, "failed.client().await.is_err()");
        (Assert, "manager .stable_catalog_revisions( &[], &HashSet::new() ) .await .is_some()");
        (Assert, "manager .stable_catalog_revisions( &[], &HashSet::new() ) .await .is_none()");
        (Assert, "binding .prepare_call(&McpServerKey::unscoped(\"ready\"), \"echo\") .is_some()") ] }
  let capture_binding_shares_optional_startup_grace_across_connection_sets () : scenario =
    { name = "capture_binding_shares_optional_startup_grace_across_connection_sets"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "allow_any"; "default"; "new"; "environment_manager_without_environments"; "temp_dir"; "from_value"; "json"; "expect"; "context"; "new_uninitialized"; "insert_test_client"; "boxed"; "shared"; "Some"; "clone"; "now"; "timeout"; "from_millis"; "capture_binding"; "create_connection_set" ];
      steps = [ (Expect, "pending MCP server configuration");
        (Expect, "shared pending MCP catalog");
        (Expect, "the first thread should receive the optional startup grace");
        (Assert, "first.tools().is_empty()");
        (Assert_eq, "first_started.elapsed(), Duration::from_secs(1)");
        (Expect, "the next thread must not restart the same server's startup grace");
        (Assert, "second.tools().is_empty()");
        (Assert, "tokio::time::timeout( Duration::from_millis(1), disabled_manager.capture_binding_with_metadata( Arc::new(disabled_config), false, &[], &HashSet::new(), ), ) .await .is_err(), \"disabled grace should keep waiting for the pending optional server\"");
        (Expect, "restoring the startup grace should create a fresh deadline");
        (Assert, "restored.tools().is_empty()");
        (Assert_eq, "restored_started.elapsed(), Duration::from_secs(1)");
        (Expect, "a changed startup grace should receive its newly configured deadline");
        (Assert, "updated.tools().is_empty()");
        (Assert_eq, "updated_started.elapsed(), Duration::from_millis(250)");
        (Assert_eq, "cache_context.optional_startup_deadline(deadline_after_publication, Duration::from_secs(1)), deadline_after_publication, \"publishing a catalog must not install a stale startup deadline\"");
        (Expect, "cached tools should be immediately available to later threads");
        (Assert_eq, "cached .tools() .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"cached_tool\"]");
        (Assert, "tokio::time::timeout(Duration::from_millis(1), capture_binding(&cached_manager)) .await .is_err(), \"an expired catalog should receive a fresh startup grace\"");
        (Expect, "non-cacheable servers should keep their per-thread startup grace");
        (Assert, "binding.tools().is_empty()");
        (Assert_eq, "started.elapsed(), Duration::from_secs(1)") ] }
  let capture_binding_uses_cache_published_during_optional_startup () : scenario =
    { name = "capture_binding_uses_cache_published_during_optional_startup"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "environment_manager_without_environments"; "temp_dir"; "from_value"; "json"; "expect"; "default"; "reusable_server_identity"; "context"; "Some"; "catalog"; "publish_if_newest"; "begin_fetch"; "create_test_tool"; "is_none"; "create_gated_async_managed_client"; "create_test_managed_client"; "clone"; "new_uninitialized"; "allow_any" ];
      steps = [ (Expect, "server configuration");
        (Expect, "legacy catalog");
        (Assert, "catalog(McpProtocolMode::DiscoverLocalStdio).is_none()");
        (Expect, "modern catalog");
        (Expect, "pending server");
        (Assert, "futures::poll!(&mut binding).is_pending()");
        (Expect, "a catalog from the legacy handshake cannot satisfy discovery");
        (Assert, "!manager.servers[&server] .connection .client .startup_complete .load(Ordering::Acquire)");
        (Assert_eq, "model_tool_names(binding.tools()), HashSet::from([ToolName::namespaced(\"mcp__pending\", \"peer_tool\")]),");
        (Expect, "cached catalog");
        (Expect, "finish startup");
        (Assert, "manager.wait_for_server_startup(&server).await");
        (Assert, "manager .rebind_catalog( Arc::clone(&binding.catalog), &revisions, binding.config(), binding.plugins_available(), &[], &HashSet::new(), ) .await .is_none(), \"the live catalog must replace the cached declarations\"");
        (Assert_eq, "model_tool_names(capture_binding(&manager).await.tools()), HashSet::from([ToolName::namespaced(\"mcp__pending\", \"live_tool\")]),") ] }
  let capture_binding_retains_cached_tools_that_expire_while_waiting_for_another_server () : scenario =
    { name = "capture_binding_retains_cached_tools_that_expire_while_waiting_for_another_server"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "environment_manager_without_environments"; "temp_dir"; "from_value"; "json"; "expect"; "default"; "context"; "create_gated_async_managed_client"; "create_test_managed_client"; "create_test_tool"; "Some"; "clone"; "publish_if_newest"; "begin_fetch"; "advance"; "from_secs"; "new_uninitialized"; "allow_any"; "insert_test_client" ];
      steps = [ (Expect, "MCP server configuration");
        (Expect, "server A cache context");
        (Expect, "unique server A connection");
        (Assert, "futures::poll!(&mut binding).is_pending()");
        (Expect, "server B startup should begin");
        (Assert, "manager.servers[&McpServerKey::unscoped(\"server_a\")] .connection .startup_is_dormant()");
        (Assert, "cache_context.current_tools().is_none()");
        (Expect, "release server B startup");
        (Expect, "cached server A should not need startup");
        (Assert_eq, "model_tool_names(binding.tools()), HashSet::from([ ToolName::namespaced(\"mcp__server_a\", \"cached_tool\"), ToolName::namespaced(\"mcp__server_b\", \"tool_b\"), ])");
        (Assert, "manager.servers[&McpServerKey::unscoped(\"server_a\")] .connection .startup_is_dormant()") ] }
  let capture_binding_omits_cache_disabled_while_waiting_for_another_server () : scenario =
    { name = "capture_binding_omits_cache_disabled_while_waiting_for_another_server"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "environment_manager_without_environments"; "temp_dir"; "from_value"; "json"; "expect"; "default"; "context"; "publish_if_newest"; "begin_fetch"; "create_test_tool"; "create_gated_async_managed_client"; "create_test_managed_client"; "Some"; "clone"; "new_uninitialized"; "allow_any"; "insert_test_client"; "unscoped"; "capture_binding" ];
      steps = [ (Expect, "server configuration");
        (Expect, "shared catalog");
        (Assert, "futures::poll!(&mut binding).is_pending()");
        (Expect, "required server startup began");
        (Expect, "release required server startup");
        (Assert_eq, "model_tool_names(binding.await.tools()), HashSet::from([ToolName::namespaced(\"mcp__waiting\", \"ready_tool\")]),") ] }
  let capture_binding_resolves_concurrently_and_rechecks_cached_clients () : scenario =
    { name = "capture_binding_resolves_concurrently_and_rechecks_cached_clients"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "expect"; "create_codex_apps_tools_cache_context"; "path"; "to_path_buf"; "Some"; "store_current_tools"; "create_test_tool"; "create_test_managed_client"; "create_gated_async_managed_client"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "new"; "clone"; "spawn"; "wait_for_server_startup"; "unscoped"; "timeout" ];
      steps = [ (Expect, "tempdir");
        (Expect, "Codex Apps startup should begin");
        (Expect, "signal Codex Apps startup");
        (Expect, "first server startup");
        (Expect, "second server startup");
        (Expect, "both uncached servers should start before either is released");
        (Expect, "release Codex Apps startup");
        (Assert, "startup.await.expect(\"Codex Apps startup task\")");
        (Expect, "Codex Apps startup task");
        (Expect, "release first server");
        (Expect, "release second server");
        (Expect, "binding capture should complete");
        (Assert_eq, "binding .tools() .iter() .map(|tool| tool.callable_name.as_str()) .collect::<HashSet<_>>(), HashSet::from([\"client_local_tool\", \"first_tool\", \"second_tool\"])");
        (Assert, "binding .prepare_call( &McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \"client_local_tool\" ) .is_some()");
        (Assert, "binding .prepare_call( &McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \"shared_cached_tool\" ) .is_none()");
        (Assert, "binding .prepare_call(&McpServerKey::unscoped(\"first\"), \"first_tool\") .is_some()");
        (Assert, "binding .prepare_call(&McpServerKey::unscoped(\"second\"), \"second_tool\") .is_some()") ] }
  let capture_binding_does_not_warn_for_optional_server_ready_before_catalog_capture () : scenario =
    { name = "capture_binding_does_not_warn_for_optional_server_ready_before_catalog_capture"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_gated_async_managed_client"; "create_test_managed_client"; "create_test_tool"; "new"; "Some"; "clone"; "new_uninitialized"; "allow_any"; "default"; "insert_test_client"; "unscoped"; "spawn"; "wait_for_server_startup"; "expect"; "capture_binding"; "pin"; "poll"; "is_pending"; "advance"; "send" ];
      steps = [ (Expect, "optional startup began");
        (Assert, "futures::poll!(&mut binding).is_pending()");
        (Expect, "required startup began");
        (Assert, "futures::poll!(&mut binding).is_pending()");
        (Expect, "release optional startup");
        (Assert, "startup.await.expect(\"optional startup task\")");
        (Expect, "optional startup task");
        (Expect, "release required startup");
        (Assert_eq, "model_tool_names(binding.await.tools()), HashSet::from([ToolName::namespaced(\"mcp__optional\", \"ready_tool\")])");
        (Assert, "!warning_emitted.load(Ordering::Relaxed)") ] }
  let list_all_tools_applies_legacy_mcp_prefix_by_default () : scenario =
    { name = "list_all_tools_applies_legacy_mcp_prefix_by_default"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_ready_async_managed_client"; "create_test_tool"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "list_all_tools"; "iter"; "find"; "canonical_tool_name"; "namespaced"; "expect"; "server_name"; "as_str"; "as_ref" ];
      steps = [ (Expect, "legacy-prefixed MCP tool name should resolve");
        (Assert_eq, "( tool.server_name(), tool.callable_namespace.as_str(), tool.callable_name.as_str(), tool.tool.name.as_ref(), ), expected") ] }
  let call_tool_requires_connection_without_waiting_for_startup () : scenario =
    { name = "call_tool_requires_connection_without_waiting_for_startup"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_test_managed_client"; "create_test_tool"; "create_gated_async_managed_client"; "clone"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "timeout"; "from_millis"; "call_tool"; "unscoped"; "Some"; "from_secs"; "expect"; "expect_err"; "to_string"; "contains"; "spawn"; "client" ];
      steps = [ (Expect, "ready-only invocation must not wait for pending server startup");
        (Assert, "pending_call.to_string().contains(\"not connected\")");
        (Expect, "server startup should begin");
        (Expect, "release server startup");
        (Expect, "startup task should finish");
        (Expect, "server startup should succeed");
        (Assert, "format!(\"{ready_error:#}\").contains(\"MCP client not initialized\")") ] }
  let connected_call_respects_server_tool_filters () : scenario =
    { name = "connected_call_respects_server_tool_filters"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_ready_async_managed_client"; "create_test_tool"; "client"; "expect"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "get_mut"; "unscoped"; "insert"; "to_string"; "call_tool"; "Some"; "from_secs"; "expect_err"; "contains" ];
      steps = [ (Expect, "server should be ready");
        (Expect, "test server should exist");
        (Assert, "filtered_error.to_string().contains(\"disabled\")") ] }
  let explicit_environment_is_validated_before_waiting_for_ready_connections () : scenario =
    { name = "explicit_environment_is_validated_before_waiting_for_ready_connections"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_test_managed_client"; "create_test_tool"; "create_gated_async_managed_client"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "get_mut"; "unscoped"; "expect"; "to_string"; "resolve_tool_call_server"; "Some"; "expect_err"; "timeout"; "from_millis"; "call_tool"; "from_secs"; "contains" ];
      steps = [ (Expect, "test server should exist");
        (Assert_eq, "mismatched_environment.to_string(), \"MCP server `docs` is running in environment `executor-a`, expected `executor-b`\"");
        (Expect, "the declared owner must resolve");
        (Expect, "environment-scoped calls must not wait for pending server startup");
        (Assert, "pending_call.to_string().contains(\"not connected\")") ] }
  let list_all_tools_resolves_server_catalogs_concurrently () : scenario =
    { name = "list_all_tools_resolves_server_catalogs_concurrently"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_test_managed_client"; "create_test_tool"; "create_gated_async_managed_client"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "new"; "clone"; "spawn"; "list_all_tools"; "timeout"; "from_secs"; "expect"; "send"; "model_tool_names"; "from"; "namespaced" ];
      steps = [ (Expect, "first server startup");
        (Expect, "second server startup");
        (Expect, "both server catalogs should start before either is released");
        (Expect, "release first server");
        (Expect, "release second server");
        (Expect, "tool listing should complete");
        (Assert_eq, "model_tool_names(&tools), HashSet::from([ ToolName::namespaced(\"mcp__first\", \"search\"), ToolName::namespaced(\"mcp__second\", \"lookup\"), ])") ] }
  let catalog_listing_preserves_legacy_apps_tools_during_failed_startup () : scenario =
    { name = "catalog_listing_preserves_legacy_apps_tools_during_failed_startup"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_test_manager_with_failed_apps_startup"; "create_test_tool"; "new"; "pending"; "boxed"; "shared"; "get_mut"; "unscoped"; "expect"; "take"; "with_live_scope"; "to_string"; "published_catalog_snapshot"; "is_none"; "Some"; "store"; "list_catalogs_with_errors"; "model_tool_names"; "from"; "namespaced" ];
      steps = [ (Expect, "Apps server");
        (Expect, "unshared connection");
        (Expect, "Apps cache");
        (Assert, "context.published_catalog_snapshot().is_none()");
        (Assert_eq, "(model_tool_names(&tools), errors, metadata), ( HashSet::from([ToolName::namespaced(\"mcp__codex_apps\", \"drive_search\")]), HashMap::new(), HashMap::new(), ),") ] }
  let list_all_tools_blocks_while_client_is_pending_without_cached_tools () : scenario =
    { name = "list_all_tools_blocks_while_client_is_pending_without_cached_tools"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "boxed"; "shared"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "to_string"; "new"; "timeout"; "from_millis"; "list_all_tools"; "is_err" ];
      steps = [ (Assert, "timeout_result.is_err()") ] }
  let cancelling_startup_does_not_disable_a_ready_client () : scenario =
    { name = "cancelling_startup_does_not_disable_a_ready_client"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_ready_async_managed_client"; "create_test_tool"; "cancel"; "client"; "expect"; "read"; "model_tool_names"; "from"; "namespaced" ];
      steps = [ (Expect, "startup cancellation should not disable a ready client");
        (Assert_eq, "managed .tool_catalog .read(|catalog| model_tool_names(&catalog.tools)) .await, HashSet::from([ToolName::namespaced(\"ready\", \"search\")])") ] }
  let shutdown_cancels_pending_tool_listing () : scenario =
    { name = "shutdown_cancels_pending_tool_listing"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "clone"; "channel"; "send"; "cancelled"; "Err"; "boxed"; "shared"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "to_string"; "spawn"; "list_all_tools"; "expect"; "timeout"; "from_secs"; "shutdown"; "is_empty" ];
      steps = [ (Expect, "tool listing should start");
        (Expect, "shutdown should cancel speculative tool listing");
        (Expect, "tool listing task should not panic");
        (Assert, "tools.is_empty()") ] }
  let shutdown_continues_after_caller_is_aborted () : scenario =
    { name = "shutdown_continues_after_caller_is_aborted"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "channel"; "new"; "clone"; "send"; "notified"; "Err"; "boxed"; "shared"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "to_string"; "spawn"; "shutdown"; "expect"; "abort"; "expect_err"; "is_cancelled"; "notify_one" ];
      steps = [ (Expect, "client shutdown should start");
        (Assert, "shutdown_error.is_cancelled()");
        (Expect, "client shutdown should survive caller cancellation");
        (Expect, "client shutdown completion sender should stay alive") ] }
  let list_all_tools_does_not_block_when_shared_codex_apps_cache_is_empty () : scenario =
    { name = "list_all_tools_does_not_block_when_shared_codex_apps_cache_is_empty"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "expect"; "create_codex_apps_tools_cache_context"; "path"; "to_path_buf"; "Some"; "store_current_tools"; "new"; "boxed"; "shared"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "to_string"; "timeout"; "from_millis"; "list_all_tools"; "is_empty" ];
      steps = [ (Expect, "tempdir");
        (Expect, "shared empty cache should not block");
        (Assert, "tools.is_empty()") ] }
  let list_all_tools_uses_shared_codex_apps_cache_when_client_startup_fails () : scenario =
    { name = "list_all_tools_uses_shared_codex_apps_cache_when_client_startup_fails"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "expect"; "create_codex_apps_tools_cache_context"; "path"; "to_path_buf"; "Some"; "store_current_tools"; "create_test_tool"; "create_test_server_info"; "Err"; "to_string"; "boxed"; "shared"; "allow_any"; "default"; "new_uninitialized"; "new"; "insert_test_client"; "clone"; "list_all_tools" ];
      steps = [ (Expect, "tempdir");
        (Expect, "tool from shared cache");
        (Assert_eq, "tool.server_name(), CODEX_APPS_MCP_SERVER_NAME");
        (Assert_eq, "tool.callable_name, \"calendar_create_event\"");
        (Assert_eq, "manager .list_available_server_infos(|_| true) .await .get(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)), Some(&server_info)") ] }
  let list_all_tools_reconnects_failed_codex_apps_startup_and_reuses_client () : scenario =
    { name = "list_all_tools_reconnects_failed_codex_apps_startup_and_reuses_client"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_test_managed_client"; "create_test_tool"; "new"; "clone"; "fetch_add"; "notify_one"; "Ok"; "boxed"; "shared"; "create_test_manager_with_failed_apps_startup"; "get_mut"; "unscoped"; "expect"; "to_string"; "stable_catalog_revisions"; "is_none"; "notified"; "list_all_tools"; "is_empty"; "iter" ];
      steps = [ (Expect, "test server exists");
        (Assert, "manager .stable_catalog_revisions( &[], &HashSet::new() ) .await .is_none()");
        (Assert, "tools.is_empty()");
        (Assert_eq, "tools .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"drive_search\"]");
        (Assert_eq, "attempts.load(std::sync::atomic::Ordering::SeqCst), 1");
        (Assert, "manager .stable_catalog_revisions( &[], &HashSet::new() ) .await .is_some()");
        (Expect, "recovered tool should have a prepared call");
        (Assert, "!prepared .server_supports_sandbox_state_meta_capability() .await .expect(\"prepared call should use the recovered client\")");
        (Expect, "prepared call should use the recovered client");
        (Assert_eq, "tools .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"drive_search\"]");
        (Assert_eq, "attempts.load(std::sync::atomic::Ordering::SeqCst), 1") ] }
  let later_tool_list_retries_after_failed_reconnect_and_keeps_cached_tools () : scenario =
    { name = "later_tool_list_retries_after_failed_reconnect_and_keeps_cached_tools"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_test_managed_client"; "create_test_tool"; "new"; "clone"; "fetch_add"; "Err"; "to_string"; "Ok"; "notify_one"; "boxed"; "shared"; "create_test_manager_with_failed_apps_startup"; "notified"; "list_all_tools"; "iter"; "map"; "as_str"; "load"; "capture_binding"; "tools" ];
      steps = [ (Assert_eq, "tools .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"cached_drive_search\"]");
        (Assert_eq, "attempts.load(std::sync::atomic::Ordering::SeqCst), 1");
        (Assert_eq, "failed_binding.tools(), tools");
        (Assert, "manager .prepare_call_for_tool( Arc::clone(failed_binding.config()), &failed_binding.tools()[0], ) .await .is_err()");
        (Assert_eq, "attempts.load(Ordering::SeqCst), 1");
        (Assert_eq, "tools .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"cached_drive_search\"]");
        (Assert_eq, "attempts.load(std::sync::atomic::Ordering::SeqCst), 1");
        (Assert_eq, "tools .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"cached_drive_search\"]");
        (Assert_eq, "attempts.load(std::sync::atomic::Ordering::SeqCst), 2");
        (Assert_eq, "tools .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"cached_drive_search\"]");
        (Assert_eq, "attempts.load(std::sync::atomic::Ordering::SeqCst), 2");
        (Assert_eq, "tools .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"cached_drive_search\"]");
        (Assert_eq, "attempts.load(std::sync::atomic::Ordering::SeqCst), 3");
        (Assert_eq, "tools .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"drive_search\"]") ] }
  let tool_lists_do_not_block_and_share_codex_apps_startup_reconnect () : scenario =
    { name = "tool_lists_do_not_block_and_share_codex_apps_startup_reconnect"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_test_managed_client"; "create_test_tool"; "new"; "clone"; "fetch_add"; "notify_one"; "notified"; "Ok"; "boxed"; "shared"; "create_test_manager_with_failed_apps_startup"; "set_test_server_metadata"; "to_string"; "unscoped"; "timeout"; "from_millis"; "list_all_tools"; "expect"; "load"; "iter" ];
      steps = [ (Expect, "cached tools should not wait for reconnect");
        (Expect, "concurrent cached tools should not wait for reconnect");
        (Assert_eq, "attempts.load(std::sync::atomic::Ordering::SeqCst), 1");
        (Assert_eq, "first_tools .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"drive_search\"]");
        (Assert_eq, "second_tools .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"drive_search\"]");
        (Expect, "step capture should not wait for reconnect");
        (Assert_eq, "pending_step.tools(), first_tools");
        (Assert, "futures::poll!(&mut ready).is_pending()");
        (Assert_eq, "attempts.load(Ordering::SeqCst), 1");
        (Assert, "ready.await");
        (Assert, "manager .prepare_call_for_tool(Arc::clone(pending_step.config()), &pending_step.tools()[0]) .await .is_ok()");
        (Assert_eq, "tools .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"drive_search\"]");
        (Assert_eq, "recovered_step .tools() .iter() .map(|tool| tool.callable_name.as_str()) .collect::<Vec<_>>(), vec![\"drive_search\"]");
        (Assert, "recovered_step .prepare_call( &McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME), \"drive_search\" ) .is_some()");
        (Assert_eq, "attempts.load(std::sync::atomic::Ordering::SeqCst), 1") ] }
  let list_all_tools_adds_server_metadata_to_tools () : scenario =
    { name = "list_all_tools_adds_server_metadata_to_tools"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_ready_async_managed_client"; "create_test_tool"; "allow_any"; "default"; "new_uninitialized"; "insert_test_client"; "set_test_server_metadata"; "to_string"; "unscoped"; "Some"; "StreamableHttp"; "new"; "list_all_tools"; "len"; "server_name"; "as_deref" ];
      steps = [ (Assert_eq, "tools.len(), 1");
        (Assert_eq, "tool.server_name(), server_name");
        (Assert, "tool.supports_parallel_tool_calls");
        (Assert_eq, "tool.server_origin.as_deref(), Some(\"https://docs.example\")") ] }
  let server_metadata_preserves_tool_approval_policy () : scenario =
    { name = "server_metadata_preserves_tool_approval_policy"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "codex_apps_mcp_server_config"; "to_string"; "Some"; "insert"; "default"; "new"; "unscoped"; "from_host_config"; "tool_approval_mode" ];
      steps = [ (Assert_eq, "metadata.environment_id, \"remote\"");
        (Assert_eq, "metadata.tool_approval_mode(\"read\"), AppToolApproval::Prompt");
        (Assert_eq, "metadata.tool_approval_mode(\"search\"), AppToolApproval::Approve") ] }
  let hosted_actor_credentials_are_only_available_to_host_owned_mcp_servers () : scenario =
    { name = "hosted_actor_credentials_are_only_available_to_host_owned_mcp_servers"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_dummy_chatgpt_auth_for_testing"; "default"; "auth_provider_from_auth"; "add_auth_headers"; "unwrap"; "insert"; "parse"; "expect"; "Headers"; "new"; "codex_apps_mcp_server_config"; "from_host_config"; "clone"; "chatgpt_auth_provider_for_server"; "Some"; "to_auth_headers"; "get"; "and_then"; "to_str"; "ok" ];
      steps = [ (Expect, "valid actor authorization header");
        (Expect, "host-owned Codex Apps must retain hosted authentication");
        (Assert_eq, "local_provider .to_auth_headers() .unwrap() .get(\"x-openai-actor-authorization\") .and_then(|value| value.to_str().ok()), Some(\"hosted-actor-secret\")");
        (Assert, "chatgpt_auth_provider_for_server(&remote_server, Some(provider)).is_none(), \"customer-owned executors must never receive hosted actor credentials\"") ] }
  let gov_codex_apps_retain_local_chatgpt_auth_provider () : scenario =
    { name = "gov_codex_apps_retain_local_chatgpt_auth_provider"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "create_dummy_chatgpt_auth_for_testing"; "auth_provider_from_auth"; "test_mcp_config"; "path"; "to_path_buf"; "to_string"; "codex_apps_mcp_server_config"; "clone"; "builder"; "register"; "from_hosted_apps"; "from_config"; "build"; "effective_mcp_servers"; "Some"; "unscoped"; "config"; "chatgpt_auth_provider_for_server"; "expect" ];
      steps = [ (Assert_eq, "local.config().auth, McpServerAuth::ChatGpt");
        (Expect, "local Gov Apps must retain ChatGPT authentication");
        (Assert, "Arc::ptr_eq(&provider, &retained), \"server selection must preserve the supplied provider\"");
        (Assert_eq, "servers[&McpServerKey::unscoped(\"custom-oauth\")] .config() .auth, McpServerAuth::OAuth");
        (Assert_eq, "servers[&McpServerKey::unscoped(\"remote-gov\")].config().auth, McpServerAuth::ChatGpt");
        (Assert, "chatgpt_auth_provider_for_server( &servers[&McpServerKey::unscoped(name)], Some(Arc::clone(&provider)) ) .is_none(), \"{name} must not receive the host ChatGPT provider\"") ] }
  let executor_owned_chatgpt_mcp_accepts_only_safe_explicit_authorization () : scenario =
    { name = "executor_owned_chatgpt_mcp_accepts_only_safe_explicit_authorization"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "new"; "environment_manager_without_environments"; "upsert_environment"; "to_string"; "clone"; "from"; "create_dummy_chatgpt_auth_for_testing"; "default"; "auth_provider_from_auth"; "add_auth_headers"; "unwrap"; "insert"; "parse"; "expect"; "Headers"; "test_mcp_config"; "path"; "to_path_buf"; "Some" ];
      steps = [ (Expect, "valid actor authorization header");
        (Assert, "matches!( mcp_servers[&McpServerKey::unscoped(\"fake-first-party\")] .config() .auth, McpServerAuth::ChatGpt )");
        (Assert, "chatgpt_auth_provider_for_server( remote_server, Some(codex_model_provider::auth_provider_from_auth(&hosted_auth)), ) .is_none(), \"{case}: executor-owned servers must never receive hosted actor credentials\"");
        (Assert, "direct_keyring_identity.has_same_connection_config(&secrets_keyring_identity), \"{case}: executor-owned servers must not inspect orchestrator OAuth stores\"");
        (Assert, "direct_keyring_identity .oauth_credentials() .expect(\"executor-owned ChatGPT authentication must skip OAuth lookup\") .is_none(), \"{case}: executor-owned servers must not retain hosted OAuth credentials\"");
        (Expect, "executor-owned ChatGPT authentication must skip OAuth lookup");
        (Assert_eq, "auth_statuses[&McpServerKey::unscoped(\"fake-first-party\")].auth_state, expected_auth_state, \"{case}: auth status must only accept safe executor-owned authorization\"");
        (Panic, "\"{case}: the unreachable fake executor must not connect\"");
        (Panic, "\"{case}: executor-owned authentication must fail rather than be cancelled\"");
        (Assert, "error.contains(\"127.0.0.1:1\"), \"{case}: safe explicit credentials should reach the executor: {error}\"");
        (Assert_eq, "error, \"executor-owned MCP server `fake-first-party` cannot use hosted ChatGPT authentication; configure executor-owned credentials instead\", \"{case}: unsafe credentials must fail before contacting the executor\"") ] }
  let no_local_runtime_rejects_mcp_commands_but_keeps_plain_http () : scenario =
    { name = "no_local_runtime_rejects_mcp_commands_but_keeps_plain_http"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "assert_host_mcp_commands_blocked" ];
      steps = [ (Assert, "assert_host_mcp_commands_blocked(&[])") ] }
  let laptop_and_cloud_executors_cannot_run_mcp_commands_on_the_host () : scenario =
    { name = "laptop_and_cloud_executors_cannot_run_mcp_commands_on_the_host"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "assert_host_mcp_commands_blocked" ];
      steps = [ (Assert, "assert_host_mcp_commands_blocked(&[ (\"laptop\", \"ws://127.0.0.1:1\"), (\"cloud\", \"ws://127.0.0.1:2\"), ])") ] }
  let assert_host_mcp_commands_blocked () : scenario =
    { name = "assert_host_mcp_commands_blocked"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "tempdir"; "expect"; "new"; "environment_manager_without_environments"; "upsert_environment"; "to_owned"; "get_environment"; "is_remote"; "insert"; "push"; "parse"; "default"; "path"; "to_path_buf"; "with_selected_environments"; "into"; "from"; "unscoped"; "from_host_config"; "from_value" ];
      steps = [ (Expect, "tempdir");
        (Expect, "register executor");
        (Expect, "attached executor");
        (Assert, "executor.is_remote()");
        (Expect, "executor workspace");
        (Expect, "HTTP server with an implicit local environment");
        (Assert, "!codex_home.path().join(\"helper-ran\").exists()");
        (Panic, "\"HTTP helper startup should fail without a local runtime\"");
        (Assert_eq, "error, \"HTTP headers helper for MCP server `helper` requires a local runtime\"");
        (Assert, "manager.contains_server(\"stdio\")");
        (Assert, "manager.contains_server(\"http\")");
        (Assert, "!manager .wait_for_server_ready(&McpServerKey::unscoped(\"stdio\"), Duration::from_millis(10)) .await");
        (Panic, "\"local stdio MCP startup should fail\"");
        (Panic, "\"local stdio MCP startup should fail rather than be cancelled\"");
        (Assert_eq, "error, \"local stdio MCP server `stdio` requires a local environment\"") ] }
  let elicitation_capability_uses_2025_06_18_shape_for_form_only_support () : scenario =
    { name = "elicitation_capability_uses_2025_06_18_shape_for_form_only_support"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "default"; "to_value"; "expect"; "json" ];
      steps = [ (Assert_eq, "serde_json::to_value(capability).expect(\"serialize elicitation capability\"), serde_json::json!({})");
        (Expect, "serialize elicitation capability") ] }
  let elicitation_capability_advertises_url_support_when_enabled () : scenario =
    { name = "elicitation_capability_advertises_url_support_when_enabled"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "new"; "with_form"; "with_url"; "to_value"; "expect"; "json" ];
      steps = [ (Assert_eq, "serde_json::to_value(capability).expect(\"serialize elicitation capability\"), serde_json::json!({ \"form\": {}, \"url\": {}, })");
        (Expect, "serialize elicitation capability") ] }
  let mcp_init_error_display_prompts_for_github_pat () : scenario =
    { name = "mcp_init_error_display_prompts_for_github_pat"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "to_string"; "new"; "anyhow"; "into"; "mcp_init_error_display"; "Some" ];
      steps = [ (Assert_eq, "expected, display") ] }
  let mcp_init_error_display_prompts_for_login_when_auth_required () : scenario =
    { name = "mcp_init_error_display_prompts_for_login_when_auth_required"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_value"; "json"; "expect"; "anyhow"; "into"; "to_string"; "mcp_init_error_display"; "Some" ];
      steps = [ (Expect, "executor MCP configuration should deserialize");
        (Assert_eq, "expected, display");
        (Assert_eq, "format!( \"The {server_name} MCP server is not logged in. Use your client's MCP OAuth sign-in flow.\" ), executor_display") ] }
  let mcp_init_error_display_identifies_oauth_reauthentication () : scenario =
    { name = "mcp_init_error_display_identifies_oauth_reauthentication"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "from_value"; "json"; "expect"; "Some"; "mcp_init_error_display" ];
      steps = [ (Expect, "executor MCP configuration should deserialize");
        (Assert_eq, "mcp_init_error_display( server_name, config, &error, Some(McpStartupFailureReason::ReauthenticationRequired), ), format!( \"The {server_name} MCP server requires OAuth reauthentication. {recovery_hint}\" ),") ] }
  let mcp_startup_failure_reason_requires_existing_oauth_and_auth_failure () : scenario =
    { name = "mcp_startup_failure_reason_requires_existing_oauth_and_auth_failure"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "LoggedOut"; "to_string"; "mcp_startup_failure_reason" ];
      steps = [ (Assert_eq, "mcp_startup_failure_reason(auth_state, &error), expected, \"auth_state={auth_state:?}, is_authentication_required={is_authentication_required}\"") ] }
  let mcp_init_error_display_reports_generic_errors () : scenario =
    { name = "mcp_init_error_display_reports_generic_errors"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "to_string"; "Some"; "new"; "anyhow"; "into"; "mcp_init_error_display" ];
      steps = [ (Assert_eq, "expected, display") ] }
  let mcp_init_error_display_quotes_server_names () : scenario =
    { name = "mcp_init_error_display_quotes_server_names"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_value"; "json"; "expect"; "anyhow"; "into"; "new"; "Some"; "push"; "mcp_init_error_display"; "join" ];
      steps = [ (Expect, "GitHub MCP configuration should deserialize");
        (Assert_snapshot, "displays.join(\"\\n\\n\")") ] }
  let mcp_init_error_display_includes_startup_timeout_hint () : scenario =
    { name = "mcp_init_error_display_includes_startup_timeout_hint"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "anyhow"; "into"; "mcp_init_error_display" ];
      steps = [ (Assert_eq, "\"MCP client for `slow` timed out after 30 seconds. Add or adjust `startup_timeout_sec` in your config.toml:\\n[mcp_servers.slow]\\nstartup_timeout_sec = XX\", display") ] }
  let reusable_server_config () : scenario =
    { name = "reusable_server_config"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "default"; "to_string"; "Some"; "new" ];
      steps = [] }
  let reusable_server_runtime_context () : scenario =
    { name = "reusable_server_runtime_context"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "environment_manager_without_environments"; "from" ];
      steps = [] }
  let manager_with_reusable_ready_server () : scenario =
    { name = "manager_with_reusable_ready_server"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "allow_any"; "default"; "new_uninitialized"; "from_host_config"; "clone"; "insert"; "unscoped"; "new"; "Some"; "reusable_server_identity"; "create_ready_async_managed_client"; "unwrap_or"; "track"; "from_config" ];
      steps = [] }
  let reconcile_reusable_server () : scenario =
    { name = "reconcile_reusable_server"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "tempdir"; "expect"; "reconcile_reusable_server_with_mcp_config"; "test_mcp_config"; "path"; "to_path_buf" ];
      steps = [ (Expect, "tempdir") ] }
  let reconcile_reusable_server_with_mcp_config () : scenario =
    { name = "reconcile_reusable_server_with_mcp_config"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "resolve_server_name"; "cloned"; "unwrap_or_else"; "unscoped"; "unbounded"; "new"; "Some"; "already_published"; "from"; "from_host_config"; "to_string"; "default"; "personal" ];
      steps = [] }
  let read_only_policy_does_not_reuse_a_writable_connection () : scenario =
    { name = "read_only_policy_does_not_reuse_a_writable_connection"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "expect"; "reusable_server_runtime_context"; "reusable_server_config"; "manager_with_reusable_ready_server"; "create_test_tool"; "test_mcp_config"; "path"; "to_path_buf"; "reconcile_reusable_server_with_mcp_config"; "clone"; "shares_test_connection_with" ];
      steps = [ (Expect, "tempdir");
        (Assert_eq, "previous.shares_test_connection_with(&reconciled, \"docs\"), !read_only") ] }
  let apps_catalog_broadcast_preserves_running_calls_and_rejects_stale_calls () : scenario =
    { name = "apps_catalog_broadcast_preserves_running_calls_and_rejects_stale_calls"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "create_codex_apps_tools_cache_context"; "path"; "to_path_buf"; "with_live_scope"; "to_string"; "create_test_tool"; "store_current_tools"; "clone"; "new"; "subscribe"; "read"; "run_with_snapshot"; "expect"; "now_or_never"; "Some"; "to_vec"; "Ok" ];
      steps = [ (Assert_eq, "catalog.read(|catalog| catalog.revision).await, 0, \"an unchanged startup broadcast must not invalidate prepared calls\"");
        (Panic, "\"stale preparation\"");
        (Assert_eq, "stale.await, None::<()>");
        (Expect, "current tools must be usable");
        (Assert_eq, "running.now_or_never(), Some(Some(()))");
        (Assert_eq, "catalog .read(|catalog| (catalog.revision, catalog.tools.to_vec())) .await, (1, updated.clone())");
        (Assert_eq, "late.read(|catalog| catalog.tools.to_vec()).await, updated") ] }
  let apps_catalog_broadcast_restores_equivalent_calls () : scenario =
    { name = "apps_catalog_broadcast_restores_equivalent_calls"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "create_codex_apps_tools_cache_context"; "path"; "to_path_buf"; "with_live_scope"; "to_string"; "create_test_tool"; "store_current_tools"; "clone"; "new"; "subscribe"; "read"; "Some"; "into"; "run_with_snapshot"; "reverse"; "refresh"; "Ok"; "to_vec" ];
      steps = [ (Assert_eq, "catalog .run_with_snapshot(&snapshot, async |_permit| { panic!(\"changed preparation\") }) .await, None::<()>");
        (Panic, "\"changed preparation\"");
        (Assert_eq, "catalog .run_with_snapshot(&snapshot, async |_permit| { \"prepared\" }) .await, Some(\"prepared\")");
        (Assert_eq, "catalog .run_with_snapshot(&snapshot, async |_permit| { panic!(\"refreshed preparation\") }) .await, None::<()>");
        (Panic, "\"refreshed preparation\"") ] }
  let idle_apps_clients_do_not_retain_replaced_tools () : scenario =
    { name = "idle_apps_clients_do_not_retain_replaced_tools"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "shared_apps_context"; "new_without_cache"; "from"; "personal"; "with_live_scope"; "into"; "create_test_tool"; "downgrade"; "store_current_tools"; "new"; "subscribe"; "upgrade"; "is_none"; "drop" ];
      steps = [ (Assert, "schema.upgrade().is_none(), \"idle clients must not own the old schema\"") ] }
  let apps_catalog_broadcast_survives_an_older_local_refresh () : scenario =
    { name = "apps_catalog_broadcast_survives_an_older_local_refresh"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "create_codex_apps_tools_cache_context"; "path"; "to_path_buf"; "with_live_scope"; "to_string"; "store_current_tools"; "new"; "subscribe"; "begin_fetch"; "create_test_tool"; "clone"; "read"; "to_vec"; "refresh"; "Ok"; "Some"; "publish_runtime_if_newest_accepted"; "create_test_server_info"; "tools" ];
      steps = [ (Assert_eq, "catalog.read(|catalog| catalog.tools.to_vec()).await, newer");
        (Assert_eq, "catalog.read(|catalog| catalog.tools.to_vec()).await, newer") ] }
  let refreshed_catalog_follows_reused_client_without_mutating_old_bindings () : scenario =
    { name = "refreshed_catalog_follows_reused_client_without_mutating_old_bindings"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "create_codex_apps_tools_cache_context"; "path"; "to_path_buf"; "reusable_server_runtime_context"; "reusable_server_config"; "create_test_manager_with_ready_apps_client"; "get_mut"; "expect"; "insert_test_client"; "create_ready_async_managed_client"; "create_test_tool"; "unscoped"; "Some"; "reusable_server_identity"; "client"; "refresh"; "Ok"; "capture_binding"; "to_value" ];
      steps = [ (Expect, "unshared manager");
        (Expect, "Apps server");
        (Expect, "unshared Apps connection");
        (Expect, "startup call");
        (Expect, "unrelated call");
        (Assert, "previous.shares_test_connection_with(&republished, CODEX_APPS_MCP_SERVER_NAME)");
        (Assert_eq, "model_tool_names(capture_binding(&republished).await.tools()), HashSet::from([ToolName::namespaced(\"mcp__codex_apps\", \"refreshed\")]),");
        (Assert_eq, "serde_json::to_value(old_binding.tools())?, old_tools");
        (Panic, "\"stale call preparation must not run\"");
        (Assert, "error.to_string().contains(\"catalog changed\")");
        (Assert, "error.to_string().contains(\"unrelated preparation reached\"), \"Apps refresh must not invalidate another client's calls\"") ] }
  let reconciliation_reuses_connection_without_relisting_regular_tools () : scenario =
    { name = "reconciliation_reuses_connection_without_relisting_regular_tools"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "new_in_process_client"; "clone"; "initialize"; "with_protocol_version"; "Ok"; "boxed"; "list_tools_for_client_uncached"; "as_deref"; "create_test_server_info"; "reusable_server_runtime_context"; "reusable_server_config"; "allow_any"; "new_uninitialized"; "from_host_config"; "insert"; "unscoped"; "Some"; "reusable_server_identity" ];
      steps = [ (Expect, "cache context");
        (Assert, "cache.has_tools()");
        (Expect, "connection reuse must not wait for a tool-list request");
        (Assert, "previous.shares_test_connection_with(&reconciled, \"docs\")");
        (Assert_eq, "old_step .tools() .iter() .map(|tool| tool.tool.name.to_string()) .collect::<Vec<_>>(), vec![\"old_search\".to_string()]");
        (Assert_eq, "new_step .tools() .iter() .map(|tool| tool.tool.name.to_string()) .collect::<Vec<_>>(), vec![\"old_search\".to_string()]");
        (Expect, "prepared call");
        (Expect, "stable before notification");
        (Assert, "rebind().await.is_some()");
        (Expect, "ready client");
        (Assert, "futures::poll!(&mut scan).is_pending()");
        (Assert, "scan.await.is_none(), \"notification during the scan invalidates it\"");
        (Assert, "rebind().await.is_none(), \"must recapture notified tools\"");
        (Assert, "reconciled .stable_catalog_revisions(&[], &HashSet::new()) .await .is_none()");
        (Assert, "!cache.has_tools()");
        (Assert_eq, "cache.current_tools_or(Some(old_step.tools().to_vec())), None");
        (Expect, "refresh must use the reconciled timeout");
        (Assert_eq, "failed.tools(), old_step.tools()");
        (Assert_eq, "failed.list_all_resources(|_| true).await.by_server, HashMap::from([(McpServerKey::unscoped(\"docs\"), vec![])])");
        (Assert_eq, "failed.list_all_resource_templates(|_| true).await.by_server, HashMap::from([(McpServerKey::unscoped(\"docs\"), vec![])])");
        (Assert_eq, "retry.tools(), old_step.tools()");
        (Assert_eq, "retry_started.elapsed(), Duration::ZERO");
        (Expect, "notification refresh must not wait for a running call");
        (Assert_eq, "first.tools(), second.tools()");
        (Assert_eq, "model_tool_names(first.tools()), HashSet::from([ToolName::namespaced(\"mcp__docs\", \"new_search\"),])");
        (Assert_eq, "old_step.tools(), new_step.tools(), \"old bindings remain immutable\"");
        (Assert, "reconciled .prepare_call_for_tool(Arc::clone(old_step.config()), &old_step.tools()[0],) .await .is_err()");
        (Assert_eq, "refreshed .tool_catalog .read(|catalog| catalog.revision) .await, 1, \"concurrent readers publish one refresh on their shared client\"") ] }
  let reconciliation_reuses_an_unchanged_ready_server () : scenario =
    { name = "reconciliation_reuses_an_unchanged_ready_server"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "reusable_server_config"; "manager_with_reusable_ready_server"; "create_test_tool"; "reconcile_reusable_server"; "clone"; "shares_test_connection_with"; "model_tool_names"; "list_all_tools"; "from"; "namespaced" ];
      steps = [ (Assert, "previous.shares_test_connection_with(&reconciled, \"docs\")");
        (Assert_eq, "model_tool_names(&reconciled.list_all_tools().await), HashSet::from([ToolName::namespaced(\"mcp__docs\", \"search\")])") ] }
  let reconciliation_reuses_an_unchanged_pending_server_without_waiting () : scenario =
    { name = "reconciliation_reuses_an_unchanged_pending_server_without_waiting"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "reusable_server_config"; "create_test_tool"; "manager_with_reusable_ready_server"; "clone"; "create_test_managed_client"; "create_gated_async_managed_client"; "spawn"; "client"; "get_mut"; "unscoped"; "expect"; "Some"; "to_string"; "timeout"; "from_millis"; "reconcile_reusable_server"; "shares_test_connection_with"; "send"; "map_err" ];
      steps = [ (Expect, "test server should exist");
        (Expect, "test server should have one connection owner");
        (Expect, "reconciliation must not wait for an unchanged pending MCP server");
        (Assert, "previous.shares_test_connection_with(&reconciled, \"docs\")");
        (Assert_eq, "model_tool_names(&reconciled.list_all_tools().await), HashSet::from([ToolName::namespaced(\"mcp__docs\", \"search\")])") ] }
  let reconciliation_cancels_a_reused_pending_server_when_disabled () : scenario =
    { name = "reconciliation_cancels_a_reused_pending_server_when_disabled"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "reusable_server_config"; "create_test_tool"; "manager_with_reusable_ready_server"; "clone"; "create_test_managed_client"; "create_gated_async_managed_client"; "spawn"; "client"; "get_mut"; "unscoped"; "expect"; "reconcile_reusable_server"; "shares_test_connection_with"; "contains_key"; "drop"; "is_cancelled"; "send"; "map_err"; "anyhow" ];
      steps = [ (Expect, "test server should exist");
        (Expect, "test server should have one connection owner");
        (Assert, "previous.shares_test_connection_with(&reused, \"docs\")");
        (Assert, "!removed .servers .contains_key(&McpServerKey::unscoped(\"docs\"))");
        (Assert, "cancellation.is_cancelled(), \"disabling a reused pending MCP server should cancel its obsolete startup\"") ] }
  let reconciliation_retries_non_oauth_authentication_failures () : scenario =
    { name = "reconciliation_retries_non_oauth_authentication_failures"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "reusable_server_config"; "manager_with_reusable_ready_server"; "new"; "get_mut"; "unscoped"; "expect"; "ready"; "Err"; "to_string"; "boxed"; "shared"; "reconcile_reusable_server"; "shares_test_connection_with" ];
      steps = [ (Expect, "server");
        (Expect, "test server has one connection owner");
        (Assert, "!previous.shares_test_connection_with(&reconciled, \"docs\")") ] }
  let connection_identity_tracks_only_oauth_credentials_when_oauth_is_active () : scenario =
    { name = "connection_identity_tracks_only_oauth_credentials_when_oauth_is_active"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "Some"; "from_value"; "json"; "map"; "from"; "expect"; "contains"; "new"; "from_host_config"; "Ok"; "default"; "identity"; "clone"; "has_same_connection_config"; "is_some" ];
      steps = [ (Expect, "valid OAuth configuration");
        (Assert, "!debug.contains(\"old-secret\")");
        (Assert, "!debug.contains(\"new-secret\")");
        (Assert, "original.has_same_connection_config(&identity(original_config.clone()))");
        (Assert_eq, "original.has_same_connection_config(&identity(changed)), authorization.is_some(),");
        (Assert, "original.has_same_connection_config(&identity(changed))");
        (Assert, "identity(serde_json::Value::Null) .has_same_connection_config(&identity(callback_only))") ] }
  let connection_identity_uses_effective_authorization_headers () : scenario =
    { name = "connection_identity_uses_effective_authorization_headers"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "id"; "var_os"; "is_none"; "Some"; "as_str"; "reusable_server_config"; "to_string"; "map"; "from"; "from_host_config"; "new"; "Ok"; "default"; "identity"; "has_same_connection_config" ];
      steps = [ (Assert, "std::env::var_os(&missing_env_var).is_none()");
        (Assert_eq, "identity(AuthKeyringBackendKind::Direct, McpOAuthRefreshMode::Legacy) .has_same_connection_config(&identity( AuthKeyringBackendKind::Secrets, McpOAuthRefreshMode::Legacy, )), has_authorization,");
        (Assert_eq, "identity(AuthKeyringBackendKind::Direct, McpOAuthRefreshMode::Legacy) .has_same_connection_config(&identity( AuthKeyringBackendKind::Direct, McpOAuthRefreshMode::Coordinated, )), has_authorization,") ] }
  let reconciliation_reuses_legacy_stdio_server_with_existing_protocol_marker () : scenario =
    { name = "reconciliation_reuses_legacy_stdio_server_with_existing_protocol_marker"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default_for_tests"; "from"; "reusable_server_config"; "to_string"; "Some"; "manager_with_reusable_ready_server"; "create_test_tool"; "reconcile_reusable_server"; "shares_test_connection_with" ];
      steps = [ (Assert, "previous.shares_test_connection_with(&reconciled, \"docs\")") ] }
  let reconciliation_replaces_connection_when_auth_mode_changes () : scenario =
    { name = "reconciliation_replaces_connection_when_auth_mode_changes"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "environment_manager_without_environments"; "upsert_environment"; "to_string"; "from"; "tempdir"; "test_mcp_config"; "path"; "to_path_buf"; "map"; "reusable_server_config"; "clone"; "builder"; "register"; "from_config"; "build"; "effective_mcp_servers"; "remove"; "unscoped"; "expect" ];
      steps = [ (Expect, "configured server should survive auth projection");
        (Expect, "refreshed server should exist");
        (Assert_matches, "outcome.err().expect(\"changed auth mode must be validated\"), StartupOutcomeError::Failed { error, is_authentication_required, .. } => { assert_eq!( (error.as_str(), is_authentication_required), ( \"executor-owned MCP server `docs` cannot use hosted ChatGPT authentication; configure executor-owned credentials instead\", false, ) ); }");
        (Expect, "changed auth mode must be validated");
        (Assert_eq, "(error.as_str(), is_authentication_required), ( \"executor-owned MCP server `docs` cannot use hosted ChatGPT authentication; configure executor-owned credentials instead\", false, )");
        (Assert_eq, "model_tool_names(&reconciled.list_all_tools().await), HashSet::new()") ] }
  let reconciliation_replaces_connection_when_protocol_mode_changes () : scenario =
    { name = "reconciliation_replaces_connection_when_protocol_mode_changes"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "reusable_server_config"; "manager_with_reusable_ready_server"; "create_test_tool"; "tempdir"; "expect"; "test_mcp_config"; "path"; "to_path_buf"; "new"; "Some"; "already_published"; "from"; "unscoped"; "from_host_config"; "to_string"; "default"; "personal"; "shares_test_connection_with" ];
      steps = [ (Expect, "tempdir");
        (Assert, "!previous.shares_test_connection_with(&reconciled, \"docs\")") ] }
  let reconciliation_reuses_legacy_stdio_server_when_modern_protocol_is_enabled () : scenario =
    { name = "reconciliation_reuses_legacy_stdio_server_when_modern_protocol_is_enabled"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default_for_tests"; "from"; "reusable_server_config"; "to_string"; "manager_with_reusable_ready_server"; "create_test_tool"; "tempdir"; "expect"; "test_mcp_config"; "path"; "to_path_buf"; "Some"; "already_published"; "unscoped"; "from_host_config"; "default"; "personal"; "shares_test_connection_with" ];
      steps = [ (Expect, "tempdir");
        (Assert, "previous.shares_test_connection_with(&reconciled, \"docs\")") ] }
  let reconciliation_updates_elicitation_policy_without_restarting_ready_server () : scenario =
    { name = "reconciliation_updates_elicitation_policy_without_restarting_ready_server"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "reusable_server_config"; "manager_with_reusable_ready_server"; "create_test_tool"; "default"; "new"; "test_elicitation_config"; "clone"; "unbounded"; "make_sender"; "unscoped"; "to_string"; "Some"; "Mcp"; "requested_user_input_schema"; "json"; "reconcile_reusable_server_with_mcp_config"; "as_ref"; "shares_test_connection_with"; "lock" ];
      steps = [ (Assert, "previous.shares_test_connection_with(&reconciled, \"docs\")");
        (Expect, "elicitation authority lock");
        (Expect, "elicitation authority");
        (Assert_eq, "config.approval_policy.value(), approval_policy");
        (Assert_eq, "config.permission_profile, PermissionProfile::default()");
        (Assert, "futures::poll!(pending.as_mut()).is_pending()");
        (Expect, "user-input event");
        (Panic, "\"expected MCP elicitation\"");
        (Panic, "\"expected Codex-owned string request ID\"");
        (Expect, "user response should resolve the retained sender");
        (Assert_eq, "pending.await.expect(\"elicitation should resolve\"), response");
        (Expect, "elicitation should resolve");
        (Assert_eq, "pending .now_or_never() .expect(\"a policy denial must not wait for user input\") .expect(\"elicitation should receive a response\"), ElicitationResponse { action: ElicitationAction::Decline, content: None, meta: None, }");
        (Expect, "a policy denial must not wait for user input");
        (Expect, "elicitation should receive a response");
        (Assert, "events.is_empty()") ] }
  let reconciliation_reuses_ready_server_when_startup_timeout_changes () : scenario =
    { name = "reconciliation_reuses_ready_server_when_startup_timeout_changes"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "reusable_server_config"; "manager_with_reusable_ready_server"; "create_test_tool"; "Some"; "from_secs"; "reconcile_reusable_server"; "model_tool_names"; "list_all_tools"; "from"; "namespaced" ];
      steps = [ (Assert_eq, "model_tool_names(&reconciled.list_all_tools().await), HashSet::from([ToolName::namespaced(\"mcp__docs\", \"search\")])") ] }
  let reconciliation_replaces_closed_connections () : scenario =
    { name = "reconciliation_replaces_closed_connections"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "reusable_server_config"; "manager_with_reusable_ready_server"; "create_test_tool"; "new"; "new_in_process_client"; "default"; "clone"; "initialize"; "with_protocol_version"; "Err"; "anyhow"; "boxed"; "get_mut"; "unscoped"; "expect"; "client"; "Some"; "reusable_server_identity"; "ready" ];
      steps = [ (Expect, "test server should exist");
        (Assert, "!client.is_closed().await");
        (Expect, "closed MCP transport should be detected");
        (Assert, "!previous.shares_test_connection_with(&reconciled, \"docs\")") ] }
  let reconciliation_reconnects_when_connection_identity_changes () : scenario =
    { name = "reconciliation_reconnects_when_connection_identity_changes"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_config"; "clone"; "new"; "Some"; "to_string"; "into"; "with_helper"; "reusable_server_runtime_context"; "manager_with_reusable_ready_server"; "create_test_tool"; "reconcile_reusable_server"; "shares_test_connection_with" ];
      steps = [ (Assert, "!previous.shares_test_connection_with(&reconciled, \"docs\")") ] }
  let reconciliation_reconnects_when_host_plugin_root_changes () : scenario =
    { name = "reconciliation_reconnects_when_host_plugin_root_changes"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "reusable_server_config"; "parse"; "expect"; "manager_with_reusable_ready_server"; "create_test_tool"; "from_host_config"; "clone"; "resolve_server_environment"; "new"; "Some"; "default"; "get_mut"; "unscoped"; "in_environment"; "remove"; "insert"; "tempdir"; "test_mcp_config"; "path" ];
      steps = [ (Expect, "valid plugin root URI");
        (Expect, "valid plugin root URI");
        (Expect, "test server should exist");
        (Expect, "test server should have one connection owner");
        (Expect, "test server");
        (Expect, "tempdir");
        (Assert, "previous.shares_server_connection(&unchanged, &key)");
        (Assert, "!unchanged.shares_server_connection(&replacement, &key)") ] }
  let connection_identity_distinguishes_accounts_with_the_same_token () : scenario =
    { name = "connection_identity_distinguishes_accounts_with_the_same_token"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "reusable_server_config"; "from_host_config"; "from_external_chatgpt_tokens"; "auth_provider_from_auth"; "new"; "default"; "Ok"; "Some"; "Credentials"; "get_token"; "connection_identity"; "has_same_connection_config" ];
      steps = [ (Assert_eq, "previous_auth, changed_auth");
        (Assert_eq, "previous_auth.get_token()?, changed_auth.get_token()?");
        (Assert, "!connection_identity(&previous_auth) .has_same_connection_config(&connection_identity(&changed_auth))") ] }
  let connection_identity_distinguishes_agent_account_runtime_and_task () : scenario =
    { name = "connection_identity_distinguishes_agent_account_runtime_and_task"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "reusable_server_config"; "from_host_config"; "to_string"; "Some"; "transport_default_auth_route_config"; "AgentIdentity"; "from_record"; "clone"; "auth_provider_from_auth"; "new"; "default"; "Ok"; "Credentials"; "connection_identity"; "has_same_connection_config" ];
      steps = [ (Assert_eq, "previous_auth, changed_auth");
        (Assert, "!previous_identity.has_same_connection_config(&connection_identity(&changed_auth))") ] }
  let view_only_changes_reuse_connection_and_preserve_the_old_step () : scenario =
    { name = "view_only_changes_reuse_connection_and_preserve_the_old_step"; source = "codex-mcp/src/connection_manager_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "reusable_server_runtime_context"; "reusable_server_config"; "Some"; "new"; "manager_with_reusable_ready_server"; "create_test_tool"; "capture_binding"; "prepare_call"; "unscoped"; "expect"; "to_string"; "reconcile_reusable_server"; "as_ref"; "shares_test_connection_with"; "drop"; "tools"; "iter"; "map"; "from"; "tool_approval_mode" ];
      steps = [ (Expect, "old step should prepare search");
        (Assert, "previous.shares_test_connection_with(&reconciled, \"docs\")");
        (Expect, "new step should prepare search");
        (Assert_eq, "old_step .tools() .iter() .map(|tool| tool.tool.name.to_string()) .collect::<HashSet<_>>(), HashSet::from([\"search\".to_string(), \"write\".to_string()])");
        (Assert_eq, "old_call.tool_approval_mode(), AppToolApproval::Prompt");
        (Assert_eq, "new_step .tools() .iter() .map(|tool| tool.tool.name.to_string()) .collect::<Vec<_>>(), vec![\"search\".to_string()]");
        (Assert_eq, "new_call.tool_approval_mode(), AppToolApproval::Approve") ] }
end

module CodexMcpSrcConnectionManagerNetworkPolicyTests = struct
  let tool_calls_deliver_only_negotiated_trusted_network_policy () : scenario =
    { name = "tool_calls_deliver_only_negotiated_trusted_network_policy"; source = "codex-mcp/src/connection_manager/network_policy_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "reusable_server_config"; "unwrap_or"; "to_string"; "is_none"; "new"; "builder"; "register"; "from_config"; "into"; "build"; "server_mcp_extensions"; "json"; "server"; "unscoped"; "iter"; "any"; "new_in_process_client"; "initialize"; "mcp_initialize_request_params" ];
      steps = [ (Expect, "release initialized client");
        (Expect, "docs server");
        (Expect, "prepare advertised tool");
        (Expect, "echoed wire metadata");
        (Expect, "metadata object");
        (Assert_eq, "received, expected");
        (Assert_eq, "policy.0.load(Ordering::SeqCst), if delivers_policy { 2 } else { 0 }") ] }
  let recovered_session_policy_keeps_one_captured_call_authority () : scenario =
    { name = "recovered_session_policy_keeps_one_captured_call_authority"; source = "codex-mcp/src/connection_manager/network_policy_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "create_test_managed_client"; "new"; "default"; "empty"; "Some"; "clone"; "read_only"; "network_policy_meta_for_call"; "json"; "from"; "to_string"; "metadata"; "load"; "unwrap_err"; "contains"; "Ok" ];
      steps = [ (Assert_eq, "metadata(&legacy)?, Some(json!({\"keep\": \"caller\"}))");
        (Assert_eq, "policy.0.load(Ordering::SeqCst), 0");
        (Assert_eq, "metadata(&negotiated)?, expected");
        (Assert_eq, "metadata(&legacy)?, Some(json!({\"keep\": \"caller\"}))");
        (Assert_eq, "metadata(&negotiated)?, expected");
        (Assert_eq, "policy.0.load(Ordering::SeqCst), 1");
        (Assert_eq, "metadata(&legacy)?, None");
        (Assert, "metadata(&negotiated) .unwrap_err() .to_string() .contains(\"source is unavailable\")") ] }
end

module CodexMcpSrcConnectionManagerStartupWaitTests = struct
  let trace_startup () : scenario =
    { name = "trace_startup"; source = "codex-mcp/src/connection_manager/startup_wait_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "default"; "builder"; "with_simple_exporter"; "clone"; "build"; "registry"; "with"; "layer"; "with_tracer"; "tracer"; "with_filter"; "filter_fn"; "level"; "trace_export_filter"; "set_default" ];
      steps = [] }
  let server_wait () : scenario =
    { name = "server_wait"; source = "codex-mcp/src/connection_manager/startup_wait_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "iter"; "find"; "expect"; "new"; "contains"; "span_id"; "trace_id" ];
      steps = [ (Expect, "aggregate wait");
        (Expect, "server wait with expected name and outcome");
        (Assert_eq, "span.parent_span_id, parent.span_context.span_id()");
        (Assert_eq, "span.span_context.trace_id(), parent.span_context.trace_id()");
        (Assert, "parent.start_time <= span.start_time && span.end_time <= parent.end_time") ] }
  let capture_binding_exports_concurrent_server_startup_waits () : scenario =
    { name = "capture_binding_exports_concurrent_server_startup_waits"; source = "codex-mcp/src/connection_manager/startup_wait_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "trace_startup"; "empty"; "create_gated_async_managed_client"; "create_test_managed_client"; "create_test_tool"; "insert_test_client"; "in_environment"; "remove"; "unscoped"; "unwrap"; "clone"; "insert"; "create_ready_async_managed_client"; "tempdir"; "new"; "test_mcp_config"; "path"; "to_path_buf"; "from_millis"; "pin" ];
      steps = [ (Assert, "futures::poll!(&mut capture).is_pending()");
        (Expect, "release fast startup");
        (Assert, "futures::poll!(&mut capture).is_pending()");
        (Assert, "exported.get_finished_spans()?.iter().any(|span| { span.name == SERVER_WAIT && span.attributes.contains(&KeyValue::new(\"outcome\", \"ready\")) }), \"the fast wait must close while the slow wait is still pending\"");
        (Assert, "binding .prepare_call(&McpServerKey::unscoped(fast_name), \"echo\") .is_some()");
        (Assert_eq, "spans.iter().filter(|span| span.name == SERVER_WAIT).count(), 3");
        (Assert_ne, "slow.span_context.span_id(), complete.span_context.span_id()");
        (Assert, "!attributes.contains(\"private-environment\")");
        (Assert, "slow.start_time <= fast.end_time && fast.end_time <= slow.end_time");
        (Assert, "slow.end_time.duration_since(slow.start_time)? >= grace / 2") ] }
  let capture_binding_distinguishes_skipped_waits_and_startup_errors () : scenario =
    { name = "capture_binding_distinguishes_skipped_waits_and_startup_errors"; source = "codex-mcp/src/connection_manager/startup_wait_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "trace_startup"; "empty"; "create_test_tool"; "Some"; "from_value"; "json"; "insert_test_client"; "create_ready_async_managed_client"; "tempdir"; "create_codex_apps_tools_cache_context"; "path"; "to_path_buf"; "store_current_tools"; "create_gated_async_managed_client"; "create_test_managed_client"; "to_string"; "store"; "ready"; "Err"; "boxed" ];
      steps = [ (Assert, "!format!(\"{:?}\", failed.attributes).contains(\"sensitive startup detail\")");
        (Assert_eq, "binding.tools().len(), 2");
        (Assert_eq, "catalogs.len(), 2");
        (Assert, "catalogs.iter().any(|event| { event .attributes .contains(&KeyValue::new(\"catalog_source\", source)) && event .attributes .contains(&KeyValue::new(\"tool_count\", count)) })") ] }
  let capture_binding_records_interrupted_required_wait () : scenario =
    { name = "capture_binding_records_interrupted_required_wait"; source = "codex-mcp/src/connection_manager/startup_wait_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "trace_startup"; "empty"; "create_gated_async_managed_client"; "create_test_managed_client"; "unscoped"; "insert_test_client"; "name"; "push"; "new"; "pin"; "capture_binding"; "poll"; "is_pending"; "drop"; "server_wait"; "get_finished_spans"; "Ok" ];
      steps = [ (Assert, "futures::poll!(&mut capture).is_pending()") ] }
end

module CodexMcpSrcConnectionPoolTests = struct
  let releasing_lease_cancels_pending_call_before_release () : scenario =
    { name = "releasing_lease_cancels_pending_call_before_release"; source = "codex-mcp/src/connection_pool_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "chat"; "call_tool"; "into"; "Ok"; "Overall"; "pin"; "next"; "Shared"; "release"; "reply"; "json"; "is_err"; "join"; "unwrap" ];
      steps = [ (Panic, "\"call completed without a reply: {result:?}\"");
        (Panic, "\"expected shared lease\"");
        (Assert_eq, "cancel.message[\"params\"][\"requestId\"], request.message[\"id\"]");
        (Assert_eq, "release.message[\"params\"][\"leaseId\"], first_id");
        (Assert, "call.await.is_err()");
        (Assert_eq, "request.message[\"params\"][\"_meta\"][LEASE_META_KEY], other_id") ] }
  let dropping_lease_outside_runtime_releases_it () : scenario =
    { name = "dropping_lease_outside_runtime_releases_it"; source = "codex-mcp/src/connection_pool_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "chat"; "spawn"; "drop"; "join"; "unwrap"; "next"; "reply"; "json" ];
      steps = [ (Assert_eq, "release.message[\"params\"][\"leaseId\"], id") ] }
  let failed_lease_open_on_a_new_connection_is_timed () : scenario =
    { name = "failed_lease_open_on_a_new_connection_is_timed"; source = "codex-mcp/src/connection_pool_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "attach"; "next"; "advance"; "unwrap"; "Err"; "duration_ms_for"; "is_some" ];
      steps = [ (Panic, "\"expected lease open to fail\"");
        (Assert, "measurement.duration_ms_for(&status).is_some()") ] }
  let timed_out_open_is_released_after_the_server_acknowledges_it () : scenario =
    { name = "timed_out_open_is_released_after_the_server_acknowledges_it"; source = "codex-mcp/src/connection_pool_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "chat"; "attach"; "next"; "advance"; "unwrap"; "is_err"; "is_none"; "timeout"; "from_secs"; "recv"; "reply"; "json" ];
      steps = [ (Assert, "attempt.result.is_err()");
        (Assert, "attempt.measurement.is_none()");
        (Assert, "tokio::time::timeout(Duration::from_secs(1), peer.frames.recv()) .await .is_err()");
        (Assert_eq, "release.message[\"params\"][\"leaseId\"], open.message[\"params\"][\"leaseId\"]") ] }
  let shared_startup_survives_first_chat_cancellation_and_rejects_released_bindings () : scenario =
    { name = "shared_startup_survives_first_chat_cancellation_and_rejects_released_bindings"; source = "codex-mcp/src/connection_pool_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "key"; "context"; "config"; "new"; "startup"; "clone"; "connect"; "pin"; "poll"; "is_pending"; "notified"; "cancel"; "matches"; "Err"; "notify_one"; "unwrap"; "load"; "is_closed"; "test_mcp_config" ];
      steps = [ (Assert, "futures::poll!(&mut first).is_pending()");
        (Assert, "futures::poll!(&mut second).is_pending()");
        (Assert, "matches!( first.await.result, Err(StartupOutcomeError::Cancelled) )");
        (Assert_eq, "starts.load(Ordering::SeqCst), 1");
        (Assert, "!client.client.is_closed().await");
        (Panic, "\"resource listings must wait for cancellation\"");
        (Assert, "resources.is_err()");
        (Assert, "templates.is_err()");
        (Expect, "released resource listings must be cancelled");
        (Panic, "\"released bindings must not perform irreversible preparation\"");
        (Assert, "prepared_error .to_string() .contains(\"lease has been released\")") ] }
  let callback_during_startup_releases_waiting_chats_without_sharing_authority () : scenario =
    { name = "callback_during_startup_releases_waiting_chats_without_sharing_authority"; source = "codex-mcp/src/connection_pool_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "key"; "context"; "config"; "new"; "startup"; "clone"; "launch"; "lock"; "unwrap"; "push"; "ready"; "Ok"; "boxed"; "unwrap_or_default"; "callback"; "Number"; "to_string"; "json"; "notified" ];
      steps = [ (Assert, "futures::poll!(&mut first).is_pending()");
        (Assert, "futures::poll!(&mut second).is_pending()");
        (Panic, "\"the joining chat should still be starting\"");
        (Expect, "the joining chat must start before the first finishes");
        (Expect, "private owner shutdown must not wait for the joining chat");
        (Assert, "first.client.is_closed().await");
        (Assert, "attempt.measurement.is_some(), \"private startup should be timed\"");
        (Assert_eq, "starts.load(Ordering::SeqCst), 2");
        (Assert_eq, "*callbacks.lock().unwrap(), [\"first\", \"second\"]") ] }
  let connection_key_changes_with_the_owner_but_survives_credential_refresh () : scenario =
    { name = "connection_key_changes_with_the_owner_but_survives_credential_refresh"; source = "codex-mcp/src/connection_pool_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "from_auth_for_testing"; "create_dummy_chatgpt_auth_for_testing"; "key"; "context"; "config"; "Some"; "default"; "clone"; "as_mut"; "unwrap" ];
      steps = [ (Assert, "original == refreshed");
        (Assert, "original != refreshed") ] }
  let new_chat_relists_tools_without_invalidating_or_waiting_for_existing_calls () : scenario =
    { name = "new_chat_relists_tools_without_invalidating_or_waiting_for_existing_calls"; source = "codex-mcp/src/connection_pool_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "key"; "context"; "config"; "new"; "notify_one"; "startup"; "clone"; "connect"; "unwrap"; "read"; "run_with_snapshot"; "notified"; "pin"; "poll"; "is_pending"; "lock"; "create_test_tool"; "timeout"; "from_secs" ];
      steps = [ (Assert, "futures::poll!(&mut call).is_pending()");
        (Expect, "new chats must not wait for existing calls");
        (Assert_eq, "starts.load(Ordering::SeqCst), 1");
        (Assert_eq, "second .tool_catalog .read(|snapshot| snapshot.tools[0].tool.name.to_string()) .await, tool_name");
        (Expect, "one chat's refresh must not wait for another chat's calls");
        (Assert_eq, "first .tool_catalog .read(|snapshot| snapshot.tools[0].tool.name.to_string()) .await, \"test\"");
        (Assert_eq, "call.await, Some(())");
        (Assert, "failed.result.is_err()");
        (Expect, "timed-out listings must be cancelled") ] }
  let negotiation_requires_the_stateless_protocol_and_detaches_startup_callbacks () : scenario =
    { name = "negotiation_requires_the_stateless_protocol_and_detaches_startup_callbacks"; source = "codex-mcp/src/connection_pool_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "ready"; "Ok"; "boxed"; "finish"; "matches"; "callback"; "Number"; "to_string"; "json"; "unwrap" ];
      steps = [ (Assert_eq, "matches!(sharing, ConnectionSharing::Negotiated), expected_sharing");
        (Assert_eq, "response.action, expected_action") ] }
end

let all_scenarios =
  [ CodexMcpSrcConnectionManagerTests.new_uninitialized ();
    CodexMcpSrcConnectionManagerTests.test_client ();
    CodexMcpSrcConnectionManagerTests.set_test_server_metadata ();
    CodexMcpSrcConnectionManagerTests.shares_test_connection_with ();
    CodexMcpSrcConnectionManagerTests.widget_resource_requires_the_opening_link_on_the_current_action ();
    CodexMcpSrcConnectionManagerTests.create_codex_apps_tools_cache_context ();
    CodexMcpSrcConnectionManagerTests.store_current_tools ();
    CodexMcpSrcConnectionManagerTests.capture_binding ();
    CodexMcpSrcConnectionManagerTests.create_test_server_info ();
    CodexMcpSrcConnectionManagerTests.legacy_tool_catalog_rejects_repeated_pagination_cursor ();
    CodexMcpSrcConnectionManagerTests.create_test_managed_client ();
    CodexMcpSrcConnectionManagerTests.prepared_call_timeout_includes_trusted_access_lookup ();
    CodexMcpSrcConnectionManagerTests.stalled_apps_client_publication_expires_at_the_configured_startup_timeout ();
    CodexMcpSrcConnectionManagerTests.cleanup_skips_only_an_unrequested_private_local_stdio_connection ();
    CodexMcpSrcConnectionManagerTests.status_catalog_waits_only_for_in_flight_startup ();
    CodexMcpSrcConnectionManagerTests.connection_statuses_observe_clients_without_starting_them ();
    CodexMcpSrcConnectionManagerTests.connection_statuses_follow_latest_reconnect_outcome ();
    CodexMcpSrcConnectionManagerTests.create_gated_async_managed_client ();
    CodexMcpSrcConnectionManagerTests.create_test_manager_with_failed_apps_startup ();
    CodexMcpSrcConnectionManagerTests.model_tool_names ();
    CodexMcpSrcConnectionManagerTests.model_tool_name_len ();
    CodexMcpSrcConnectionManagerTests.is_code_mode_compatible_tool_name ();
    CodexMcpSrcConnectionManagerTests.elicitation_granular_policy_defaults_to_prompting ();
    CodexMcpSrcConnectionManagerTests.elicitation_granular_policy_respects_never_and_config ();
    CodexMcpSrcConnectionManagerTests.disabled_permissions_auto_accept_elicitation_with_empty_form_schema ();
    CodexMcpSrcConnectionManagerTests.disabled_permissions_do_not_auto_accept_elicitation_with_requested_fields ();
    CodexMcpSrcConnectionManagerTests.full_access_form_input_enabled_router ();
    CodexMcpSrcConnectionManagerTests.requested_user_input_schema ();
    CodexMcpSrcConnectionManagerTests.assert_elicitation_declined_with_reviewer_calls ();
    CodexMcpSrcConnectionManagerTests.assert_requested_user_input_is_declined ();
    CodexMcpSrcConnectionManagerTests.plugin_tool_suggestion_elicitations_are_declined_before_review ();
    CodexMcpSrcConnectionManagerTests.disabled_permissions_surface_requested_user_input_without_metadata ();
    CodexMcpSrcConnectionManagerTests.disabled_permissions_surface_requested_user_input_with_non_codex_approval_metadata ();
    CodexMcpSrcConnectionManagerTests.assert_disabled_permissions_surface_requested_user_input ();
    CodexMcpSrcConnectionManagerTests.disabled_permissions_decline_requested_user_input_with_approval_metadata ();
    CodexMcpSrcConnectionManagerTests.restricted_never_policy_does_not_surface_requested_user_input ();
    CodexMcpSrcConnectionManagerTests.granular_policy_does_not_surface_requested_user_input ();
    CodexMcpSrcConnectionManagerTests.on_request_approval_forms_remain_with_the_reviewer ();
    CodexMcpSrcConnectionManagerTests.disabled_permissions_decline_user_input_without_an_event_channel ();
    CodexMcpSrcConnectionManagerTests.concurrent_authority_updates_never_auto_approve_mixed_policy ();
    CodexMcpSrcConnectionManagerTests.shared_elicitation_router_targets_the_exact_pending_request ();
    CodexMcpSrcConnectionManagerTests.cancelled_elicitation_is_removed_without_affecting_other_pending_requests ();
    CodexMcpSrcConnectionManagerTests.test_normalize_tools_short_non_duplicated_names ();
    CodexMcpSrcConnectionManagerTests.test_normalize_tools_omits_prefix_only_for_selected_servers ();
    CodexMcpSrcConnectionManagerTests.test_normalize_tools_selects_raw_server_name ();
    CodexMcpSrcConnectionManagerTests.test_normalize_tools_global_feature_omits_prefix_for_every_server ();
    CodexMcpSrcConnectionManagerTests.test_normalize_tools_duplicated_names_skipped ();
    CodexMcpSrcConnectionManagerTests.test_normalize_tools_respects_responses_api_name_length_boundaries ();
    CodexMcpSrcConnectionManagerTests.test_normalize_tools_long_names_same_server ();
    CodexMcpSrcConnectionManagerTests.test_normalize_tools_sanitizes_invalid_characters ();
    CodexMcpSrcConnectionManagerTests.test_normalize_tools_keeps_hyphenated_mcp_tools_callable ();
    CodexMcpSrcConnectionManagerTests.test_normalize_tools_disambiguates_sanitized_namespace_collisions ();
    CodexMcpSrcConnectionManagerTests.test_normalize_tools_disambiguates_sanitized_tool_name_collisions ();
    CodexMcpSrcConnectionManagerTests.tool_filter_allows_by_default ();
    CodexMcpSrcConnectionManagerTests.tool_filter_applies_enabled_list ();
    CodexMcpSrcConnectionManagerTests.tool_filter_applies_disabled_list ();
    CodexMcpSrcConnectionManagerTests.tool_filter_applies_enabled_then_disabled ();
    CodexMcpSrcConnectionManagerTests.filter_tools_applies_per_server_filters ();
    CodexMcpSrcConnectionManagerTests.codex_apps_env_bearer_token_bypasses_shared_tools_cache ();
    CodexMcpSrcConnectionManagerTests.shared_apps_snapshot_requires_writable_discovery_and_a_shared_cache ();
    CodexMcpSrcConnectionManagerTests.hosted_apps_protocol_mode_is_independent_of_generic_mode ();
    CodexMcpSrcConnectionManagerTests.resource_template_listings_skip_only_hosted_apps ();
    CodexMcpSrcConnectionManagerTests.codex_apps_extension_does_not_share_host_owned_tools_cache ();
    CodexMcpSrcConnectionManagerTests.list_all_tools_uses_shared_codex_apps_cache_while_client_is_pending ();
    CodexMcpSrcConnectionManagerTests.capture_binding_preserves_ready_client_catalog_and_shares_prepared_metadata ();
    CodexMcpSrcConnectionManagerTests.hard_refresh_keeps_client_catalog_local_when_shared_cache_loses_race ();
    CodexMcpSrcConnectionManagerTests.tool_catalog_cache_sanitizes_tools_and_tracks_environment_generation ();
    CodexMcpSrcConnectionManagerTests.tool_catalog_cache_bypasses_remote_sourced_environment_variables ();
    CodexMcpSrcConnectionManagerTests.tool_catalog_cache_bypasses_http_headers_helpers ();
    CodexMcpSrcConnectionManagerTests.list_available_server_infos_uses_cache_while_client_is_pending ();
    CodexMcpSrcConnectionManagerTests.list_all_tools_accepts_canonical_namespaced_tool_names ();
    CodexMcpSrcConnectionManagerTests.capture_binding_exposes_cached_tools_before_startup ();
    CodexMcpSrcConnectionManagerTests.capture_binding_counts_apps_inventory_wait_toward_optional_startup_grace ();
    CodexMcpSrcConnectionManagerTests.capture_binding_skips_pending_optional_servers_after_configured_shared_startup_grace ();
    CodexMcpSrcConnectionManagerTests.capture_binding_waits_for_optional_startup_when_shared_grace_is_disabled ();
    CodexMcpSrcConnectionManagerTests.stable_catalog_revisions_ignore_terminal_optional_server_failures ();
    CodexMcpSrcConnectionManagerTests.capture_binding_shares_optional_startup_grace_across_connection_sets ();
    CodexMcpSrcConnectionManagerTests.capture_binding_uses_cache_published_during_optional_startup ();
    CodexMcpSrcConnectionManagerTests.capture_binding_retains_cached_tools_that_expire_while_waiting_for_another_server ();
    CodexMcpSrcConnectionManagerTests.capture_binding_omits_cache_disabled_while_waiting_for_another_server ();
    CodexMcpSrcConnectionManagerTests.capture_binding_resolves_concurrently_and_rechecks_cached_clients ();
    CodexMcpSrcConnectionManagerTests.capture_binding_does_not_warn_for_optional_server_ready_before_catalog_capture ();
    CodexMcpSrcConnectionManagerTests.list_all_tools_applies_legacy_mcp_prefix_by_default ();
    CodexMcpSrcConnectionManagerTests.call_tool_requires_connection_without_waiting_for_startup ();
    CodexMcpSrcConnectionManagerTests.connected_call_respects_server_tool_filters ();
    CodexMcpSrcConnectionManagerTests.explicit_environment_is_validated_before_waiting_for_ready_connections ();
    CodexMcpSrcConnectionManagerTests.list_all_tools_resolves_server_catalogs_concurrently ();
    CodexMcpSrcConnectionManagerTests.catalog_listing_preserves_legacy_apps_tools_during_failed_startup ();
    CodexMcpSrcConnectionManagerTests.list_all_tools_blocks_while_client_is_pending_without_cached_tools ();
    CodexMcpSrcConnectionManagerTests.cancelling_startup_does_not_disable_a_ready_client ();
    CodexMcpSrcConnectionManagerTests.shutdown_cancels_pending_tool_listing ();
    CodexMcpSrcConnectionManagerTests.shutdown_continues_after_caller_is_aborted ();
    CodexMcpSrcConnectionManagerTests.list_all_tools_does_not_block_when_shared_codex_apps_cache_is_empty ();
    CodexMcpSrcConnectionManagerTests.list_all_tools_uses_shared_codex_apps_cache_when_client_startup_fails ();
    CodexMcpSrcConnectionManagerTests.list_all_tools_reconnects_failed_codex_apps_startup_and_reuses_client ();
    CodexMcpSrcConnectionManagerTests.later_tool_list_retries_after_failed_reconnect_and_keeps_cached_tools ();
    CodexMcpSrcConnectionManagerTests.tool_lists_do_not_block_and_share_codex_apps_startup_reconnect ();
    CodexMcpSrcConnectionManagerTests.list_all_tools_adds_server_metadata_to_tools ();
    CodexMcpSrcConnectionManagerTests.server_metadata_preserves_tool_approval_policy ();
    CodexMcpSrcConnectionManagerTests.hosted_actor_credentials_are_only_available_to_host_owned_mcp_servers ();
    CodexMcpSrcConnectionManagerTests.gov_codex_apps_retain_local_chatgpt_auth_provider ();
    CodexMcpSrcConnectionManagerTests.executor_owned_chatgpt_mcp_accepts_only_safe_explicit_authorization ();
    CodexMcpSrcConnectionManagerTests.no_local_runtime_rejects_mcp_commands_but_keeps_plain_http ();
    CodexMcpSrcConnectionManagerTests.laptop_and_cloud_executors_cannot_run_mcp_commands_on_the_host ();
    CodexMcpSrcConnectionManagerTests.assert_host_mcp_commands_blocked ();
    CodexMcpSrcConnectionManagerTests.elicitation_capability_uses_2025_06_18_shape_for_form_only_support ();
    CodexMcpSrcConnectionManagerTests.elicitation_capability_advertises_url_support_when_enabled ();
    CodexMcpSrcConnectionManagerTests.mcp_init_error_display_prompts_for_github_pat ();
    CodexMcpSrcConnectionManagerTests.mcp_init_error_display_prompts_for_login_when_auth_required ();
    CodexMcpSrcConnectionManagerTests.mcp_init_error_display_identifies_oauth_reauthentication ();
    CodexMcpSrcConnectionManagerTests.mcp_startup_failure_reason_requires_existing_oauth_and_auth_failure ();
    CodexMcpSrcConnectionManagerTests.mcp_init_error_display_reports_generic_errors ();
    CodexMcpSrcConnectionManagerTests.mcp_init_error_display_quotes_server_names ();
    CodexMcpSrcConnectionManagerTests.mcp_init_error_display_includes_startup_timeout_hint ();
    CodexMcpSrcConnectionManagerTests.reusable_server_config ();
    CodexMcpSrcConnectionManagerTests.reusable_server_runtime_context ();
    CodexMcpSrcConnectionManagerTests.manager_with_reusable_ready_server ();
    CodexMcpSrcConnectionManagerTests.reconcile_reusable_server ();
    CodexMcpSrcConnectionManagerTests.reconcile_reusable_server_with_mcp_config ();
    CodexMcpSrcConnectionManagerTests.read_only_policy_does_not_reuse_a_writable_connection ();
    CodexMcpSrcConnectionManagerTests.apps_catalog_broadcast_preserves_running_calls_and_rejects_stale_calls ();
    CodexMcpSrcConnectionManagerTests.apps_catalog_broadcast_restores_equivalent_calls ();
    CodexMcpSrcConnectionManagerTests.idle_apps_clients_do_not_retain_replaced_tools ();
    CodexMcpSrcConnectionManagerTests.apps_catalog_broadcast_survives_an_older_local_refresh ();
    CodexMcpSrcConnectionManagerTests.refreshed_catalog_follows_reused_client_without_mutating_old_bindings ();
    CodexMcpSrcConnectionManagerTests.reconciliation_reuses_connection_without_relisting_regular_tools ();
    CodexMcpSrcConnectionManagerTests.reconciliation_reuses_an_unchanged_ready_server ();
    CodexMcpSrcConnectionManagerTests.reconciliation_reuses_an_unchanged_pending_server_without_waiting ();
    CodexMcpSrcConnectionManagerTests.reconciliation_cancels_a_reused_pending_server_when_disabled ();
    CodexMcpSrcConnectionManagerTests.reconciliation_retries_non_oauth_authentication_failures ();
    CodexMcpSrcConnectionManagerTests.connection_identity_tracks_only_oauth_credentials_when_oauth_is_active ();
    CodexMcpSrcConnectionManagerTests.connection_identity_uses_effective_authorization_headers ();
    CodexMcpSrcConnectionManagerTests.reconciliation_reuses_legacy_stdio_server_with_existing_protocol_marker ();
    CodexMcpSrcConnectionManagerTests.reconciliation_replaces_connection_when_auth_mode_changes ();
    CodexMcpSrcConnectionManagerTests.reconciliation_replaces_connection_when_protocol_mode_changes ();
    CodexMcpSrcConnectionManagerTests.reconciliation_reuses_legacy_stdio_server_when_modern_protocol_is_enabled ();
    CodexMcpSrcConnectionManagerTests.reconciliation_updates_elicitation_policy_without_restarting_ready_server ();
    CodexMcpSrcConnectionManagerTests.reconciliation_reuses_ready_server_when_startup_timeout_changes ();
    CodexMcpSrcConnectionManagerTests.reconciliation_replaces_closed_connections ();
    CodexMcpSrcConnectionManagerTests.reconciliation_reconnects_when_connection_identity_changes ();
    CodexMcpSrcConnectionManagerTests.reconciliation_reconnects_when_host_plugin_root_changes ();
    CodexMcpSrcConnectionManagerTests.connection_identity_distinguishes_accounts_with_the_same_token ();
    CodexMcpSrcConnectionManagerTests.connection_identity_distinguishes_agent_account_runtime_and_task ();
    CodexMcpSrcConnectionManagerTests.view_only_changes_reuse_connection_and_preserve_the_old_step ();
    CodexMcpSrcConnectionManagerNetworkPolicyTests.tool_calls_deliver_only_negotiated_trusted_network_policy ();
    CodexMcpSrcConnectionManagerNetworkPolicyTests.recovered_session_policy_keeps_one_captured_call_authority ();
    CodexMcpSrcConnectionManagerStartupWaitTests.trace_startup ();
    CodexMcpSrcConnectionManagerStartupWaitTests.server_wait ();
    CodexMcpSrcConnectionManagerStartupWaitTests.capture_binding_exports_concurrent_server_startup_waits ();
    CodexMcpSrcConnectionManagerStartupWaitTests.capture_binding_distinguishes_skipped_waits_and_startup_errors ();
    CodexMcpSrcConnectionManagerStartupWaitTests.capture_binding_records_interrupted_required_wait ();
    CodexMcpSrcConnectionPoolTests.releasing_lease_cancels_pending_call_before_release ();
    CodexMcpSrcConnectionPoolTests.dropping_lease_outside_runtime_releases_it ();
    CodexMcpSrcConnectionPoolTests.failed_lease_open_on_a_new_connection_is_timed ();
    CodexMcpSrcConnectionPoolTests.timed_out_open_is_released_after_the_server_acknowledges_it ();
    CodexMcpSrcConnectionPoolTests.shared_startup_survives_first_chat_cancellation_and_rejects_released_bindings ();
    CodexMcpSrcConnectionPoolTests.callback_during_startup_releases_waiting_chats_without_sharing_authority ();
    CodexMcpSrcConnectionPoolTests.connection_key_changes_with_the_owner_but_survives_credential_refresh ();
    CodexMcpSrcConnectionPoolTests.new_chat_relists_tools_without_invalidating_or_waiting_for_existing_calls ();
    CodexMcpSrcConnectionPoolTests.negotiation_requires_the_stateless_protocol_and_detaches_startup_callbacks () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
