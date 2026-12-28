(* Completeness deepening round 16 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for codex-mcp elicitation/auth/mcp/rmcp-client/runtime tests
   (95 occurrences).  Round 15 left 1,615 absent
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
let bodied_occurrences = 95
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)

module CodexMcpSrcElicitationTests = struct
  let abandonment_is_ordered_and_exactly_once_when_the_native_waiter_is_dropped () : scenario =
    { name = "abandonment_is_ordered_and_exactly_once_when_the_native_waiter_is_dropped"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "verification_fixture"; "clone"; "lock"; "unwrap"; "unbounded"; "into"; "json"; "pin"; "request_user_interaction"; "Some"; "in_environment"; "poll"; "is_pending"; "ElicitationRequest"; "recv"; "as_str"; "as_deref"; "drop"; "ElicitationAbandoned"; "len" ];
      steps = [ (Assert, "futures::poll!(&mut first).is_pending()");
        (Panic, "\"request must precede abandonment\"");
        (Assert, "futures::poll!(&mut sibling).is_pending()");
        (Panic, "\"expected sibling request\"");
        (Assert_eq, "[ ( first_request.server_name.as_str(), first_request.environment_id.as_deref() ), ( sibling_request.server_name.as_str(), sibling_request.environment_id.as_deref() ), ], [(\"server\", Some(\"first\")), (\"server\", Some(\"second\"))],");
        (Panic, "\"expected abandonment\"");
        (Assert_eq, "abandoned, ElicitationAbandonedEvent { server_name: first_request.server_name, id: first_request.id.clone() }");
        (Assert_eq, "router.requests.lock().unwrap().pending.len(), 1");
        (Panic, "\"generated token\"");
        (Assert, "router .resolve( \"server\".into(), RequestId::String(id.into()), approved_response() ) .await .is_err()");
        (Panic, "\"generated token\"");
        (Assert_eq, "sibling.await.unwrap(), approved_response()");
        (Assert, "events.try_recv().is_err()");
        (Assert, "replacement_events.try_recv().is_err()");
        (Assert, "router.requests.lock().unwrap().pending.is_empty()") ] }
  let bounded_sources_preserve_backpressure_across_close () : scenario =
    { name = "bounded_sources_preserve_backpressure_across_close"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "verification_fixture"; "lock"; "unwrap"; "clone"; "bounded"; "send"; "into"; "pin"; "request_user_interaction"; "Some"; "unscoped"; "json"; "poll"; "is_pending"; "close"; "len"; "recv"; "ElicitationRequest"; "String"; "resolve" ];
      steps = [ (Assert, "futures::poll!(&mut pending).is_pending()");
        (Assert_eq, "router.requests.lock().unwrap().pending.len(), 1");
        (Assert_eq, "events.recv().await.unwrap().id, \"queued\"");
        (Assert, "futures::poll!(&mut pending).is_pending()");
        (Panic, "\"bounded request must publish after capacity becomes available\"");
        (Panic, "\"expected generated token\"");
        (Assert_eq, "pending.await.unwrap(), approved_response()");
        (Assert, "events.try_recv().is_err()") ] }
  let abandonment_closed_receiver_cleans_up_without_delivery_or_replay () : scenario =
    { name = "abandonment_closed_receiver_cleans_up_without_delivery_or_replay"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "verification_fixture"; "lock"; "unwrap"; "clone"; "unbounded"; "close"; "pin"; "request_user_interaction"; "Some"; "unscoped"; "into"; "json"; "is_err"; "poll"; "is_pending"; "matches"; "recv"; "ElicitationRequest"; "drop"; "is_empty" ];
      steps = [ (Assert, "pending.await.is_err()");
        (Assert, "futures::poll!(&mut pending).is_pending()");
        (Assert, "matches!( events.recv().await.unwrap().msg, EventMsg::ElicitationRequest(_) )");
        (Assert, "router.requests.lock().unwrap().pending.is_empty()");
        (Assert, "events.try_recv().is_err()") ] }
  let abandonment_close_joins_elected_actions_and_rejects_retained_router_admission () : scenario =
    { name = "abandonment_close_joins_elected_actions_and_rejects_retained_router_admission"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "verification_fixture"; "lock"; "unwrap"; "clone"; "unbounded"; "into"; "json"; "pin"; "request_user_interaction"; "Some"; "unscoped"; "poll"; "is_pending"; "ElicitationRequest"; "recv"; "String"; "take_responder"; "close"; "drop"; "unwrap_err" ];
      steps = [ (Assert, "futures::poll!(&mut pending).is_pending()");
        (Panic, "\"expected published request\"");
        (Panic, "\"expected generated token\"");
        (Assert, "futures::poll!(&mut close).is_pending()");
        (Assert, "futures::poll!(&mut repeated_close).is_pending()");
        (Assert, "retained_router .request_user_interaction( Some(tx.clone()), &authority, McpServerKey::unscoped(\"server\"), request.clone(), ) .await .unwrap_err() .to_string() .contains(\"router closed\")");
        (Assert, "events.try_recv().is_err()");
        (Assert, "pending.await.is_err()");
        (Panic, "\"close must wait for the winning remover to enqueue abandonment\"");
        (Assert_eq, "abandoned, ElicitationAbandonedEvent { server_name: published.server_name, id: published.id, }");
        (Assert, "retained_router .request_user_interaction( Some(tx), &authority, McpServerKey::unscoped(\"server\"), request ) .await .is_err()");
        (Assert, "events.try_recv().is_err()") ] }
  let abandonment_close_invalidates_a_published_responder_before_returning () : scenario =
    { name = "abandonment_close_invalidates_a_published_responder_before_returning"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "verification_fixture"; "lock"; "unwrap"; "clone"; "unbounded"; "pin"; "request_user_interaction"; "Some"; "unscoped"; "into"; "json"; "poll"; "is_pending"; "ElicitationRequest"; "recv"; "close"; "is_err"; "ElicitationAbandoned"; "try_recv" ];
      steps = [ (Assert, "futures::poll!(&mut pending).is_pending()");
        (Panic, "\"expected request\"");
        (Assert, "pending.await.is_err()");
        (Panic, "\"close must enqueue abandonment before returning\"");
        (Assert_eq, "abandoned, ElicitationAbandonedEvent { server_name: published.server_name, id: published.id, }");
        (Assert, "events.try_recv().is_err()") ] }
  let abandonment_resolve_reports_failed_response_delivery_once () : scenario =
    { name = "abandonment_resolve_reports_failed_response_delivery_once"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "unbounded"; "channel"; "to_string"; "String"; "into"; "lock"; "unwrap"; "insert"; "clone"; "Some"; "drop"; "resolve"; "approved_response"; "is_err"; "close"; "ElicitationAbandoned"; "try_recv" ];
      steps = [ (Assert, "router .resolve(key.0, key.1, approved_response()) .await .is_err()");
        (Panic, "\"failed oneshot delivery must abandon the published request\"");
        (Assert_eq, "abandoned, ElicitationAbandonedEvent { server_name: \"server\".into(), id: ProtocolRequestId::String(\"published-token\".into()), }");
        (Assert, "events.try_recv().is_err()") ] }
  let approved_response () : scenario =
    { name = "approved_response"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "Some"; "json" ];
      steps = [] }
  let elicitation_fixture () : scenario =
    { name = "elicitation_fixture"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "as_ref"; "map"; "clone"; "new"; "fetch_add"; "LifecycleRegistration"; "test_elicitation_config"; "make_mut"; "insert"; "unscoped"; "default"; "bounded"; "make_sender"; "to_string"; "Some" ];
      steps = [] }
  let form_elicitations () : scenario =
    { name = "form_elicitations"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json"; "Mcp"; "as_ref"; "map"; "from"; "as_object"; "unwrap"; "clone"; "into"; "from_value" ];
      steps = [] }
  let permission_elicitation_preserves_automatic_review_decisions () : scenario =
    { name = "permission_elicitation_preserves_automatic_review_decisions"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "approved_response"; "Some"; "json"; "new"; "Ok"; "clone"; "elicitation_fixture"; "form_elicitations"; "sender"; "Number"; "unwrap"; "load"; "is_empty"; "lock" ];
      steps = [ (Assert_eq, "sender(RequestId::Number(7), request).await.unwrap(), expected");
        (Assert_eq, "reviewer.calls.load(Relaxed), expected_reviews");
        (Assert_eq, "reviewer.active_elicitations.load(Relaxed), 0");
        (Assert, "events.is_empty()");
        (Assert, "manager.router.requests.lock().unwrap().pending.is_empty()") ] }
  let elicitation_without_an_automatic_decision_prompts () : scenario =
    { name = "elicitation_without_an_automatic_decision_prompts"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "new"; "Ok"; "elicitation_fixture"; "read_only"; "clone"; "from"; "form_elicitations"; "json"; "extend"; "push"; "Mcp"; "into"; "len"; "spawn"; "sender"; "Number"; "timeout"; "from_secs"; "recv" ];
      steps = [ (Expect, "elicitation should prompt");
        (Expect, "event channel should remain open");
        (Panic, "\"expected MCP elicitation\"");
        (Assert, "!pending.is_finished()");
        (Panic, "\"expected Codex-owned string request ID\"");
        (Assert_eq, "pending.await.unwrap().unwrap(), response");
        (Assert_eq, "send_elicitation(&sender, Some(json!(true))).await, strict_auto_review_decline()");
        (Assert_eq, "reviewer.calls.load(Relaxed), expected_reviews");
        (Assert_eq, "reviewer.active_elicitations.load(Relaxed), 0");
        (Assert, "events.is_empty()");
        (Assert, "manager.router.requests.lock().unwrap().pending.is_empty()") ] }
  let assert_declined () : scenario =
    { name = "assert_declined"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "from"; "Bool"; "map"; "elicitation_fixture"; "clone"; "send_elicitation"; "Some"; "strict_auto_review_decline"; "load"; "is_empty" ];
      steps = [ (Assert_eq, "send_elicitation(&sender, Some(marker)).await, strict_auto_review_decline()");
        (Assert_eq, "reviewer.calls.load(Relaxed), expected_calls");
        (Assert, "events.is_empty()") ] }
  let closed_event_channel_immediately_cleans_up_pending_elicitation () : scenario =
    { name = "closed_event_channel_immediately_cleans_up_pending_elicitation"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "clone"; "fetch_add"; "LifecycleRegistration"; "elicitation_fixture"; "update"; "test_elicitation_config"; "Some"; "drop"; "Mcp"; "to_string"; "builder"; "build"; "unwrap"; "sender"; "Number"; "now_or_never"; "expect"; "expect_err"; "lock" ];
      steps = [ (Assert, "manager.update( test_elicitation_config( \"independent-mcp\", AskForApproval::OnRequest, PermissionProfile::Disabled ), None, Some(lifecycle), )");
        (Expect, "closed event channel must not leave an elicitation pending");
        (Assert_eq, "error.to_string(), \"failed to deliver MCP elicitation request\"");
        (Assert, "manager .router .requests .lock() .expect(\"pending request router should be available\") .pending .is_empty()");
        (Expect, "pending request router should be available");
        (Assert_eq, "active_elicitations.load(Relaxed), 0") ] }
  let strict_auto_review_respects_explicit_elicitation_denials () : scenario =
    { name = "strict_auto_review_respects_explicit_elicitation_denials"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Granular"; "matches"; "allows_mcp_elicitations"; "new"; "Ok"; "Some"; "approved_response"; "elicitation_fixture"; "clone"; "send_elicitation"; "json"; "strict_auto_review_decline"; "make_sender"; "unscoped"; "into"; "default"; "load"; "from"; "is_empty" ];
      steps = [ (Assert_eq, "send_elicitation(&sender, Some(json!(true))).await, if explicitly_denied { strict_auto_review_decline() } else { approved_response() }");
        (Assert_eq, "send_elicitation(&sender, marker).await, ElicitationResponse { meta: None, ..approved_response() },");
        (Assert_eq, "( reviewer.calls.load(Relaxed), reviewer.active_elicitations.load(Relaxed) ), (usize::from(!explicitly_denied), 0),");
        (Assert, "events.is_empty(), \"strict review must not emit an event\"") ] }
  let strict_auto_review_preserves_guardian_denials_and_cancellations () : scenario =
    { name = "strict_auto_review_preserves_guardian_denials_and_cancellations"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "json"; "new"; "Ok"; "clone"; "elicitation_fixture"; "send_elicitation"; "load"; "is_empty" ];
      steps = [ (Assert_eq, "send_elicitation(&sender, Some(json!(true))).await, response");
        (Assert_eq, "reviewer.calls.load(Relaxed), 1");
        (Assert, "events.is_empty(), \"strict review must not emit an event\"") ] }
  let strict_auto_review_fails_closed_without_a_canonical_decision () : scenario =
    { name = "strict_auto_review_fails_closed_without_a_canonical_decision"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "from_str"; "expect"; "assert_declined"; "Some"; "Ok"; "approved_response"; "Err"; "json"; "make_invalid" ];
      steps = [ (Expect, "valid malformed marker");
        (Assert, "assert_declined(marker, Some(Ok(Some(approved_response()))))");
        (Assert, "assert_declined(json!(true), Some(response))");
        (Assert, "assert_declined(json!(true), Some(Ok(Some(response))))");
        (Assert, "assert_declined(json!(true), None)") ] }
  let reused_elicitation_senders_follow_each_servers_latest_permission_authority () : scenario =
    { name = "reused_elicitation_senders_follow_each_servers_latest_permission_authority"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_mcp_config"; "temp_dir"; "allow_any"; "create_dummy_chatgpt_auth_for_testing"; "codex_apps_mcp_server_config"; "clone"; "to_string"; "builder"; "register"; "from_config"; "from_hosted_apps"; "build"; "effective_mcp_servers"; "Some"; "from_permission_profile"; "from_host_native_path"; "unwrap"; "new"; "set_server_permissions"; "attachment" ];
      steps = [ (Assert_eq, "send_elicitation(&attached, None).await.action, ElicitationAction::Decline");
        (Assert_eq, "send_elicitation(&hosted, None).await.action, ElicitationAction::Accept");
        (Assert, "manager.update( Arc::new(config.clone()), None, None, )");
        (Assert_eq, "send_elicitation(&attached, None).await.action, ElicitationAction::Accept");
        (Expect, "attached server should be registered");
        (Assert, "manager.update( Arc::new(config.clone()), None, None, )");
        (Assert_eq, "send_elicitation(&attached, None).await.action, ElicitationAction::Decline");
        (Assert, "manager.update( Arc::new(config.clone()), None, None, )");
        (Assert_eq, "send_elicitation(&hosted, None).await.action, ElicitationAction::Decline") ] }
  let verification_fixture () : scenario =
    { name = "verification_fixture"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "test_elicitation_config"; "builder"; "register"; "from_hosted_apps"; "codex_apps_mcp_server_config"; "make_mut"; "build"; "new"; "map"; "default"; "bounded"; "make_sender"; "unscoped"; "into"; "Some"; "to_string"; "json" ];
      steps = [] }
  let user_verification_requires_the_app_even_when_policy_would_approve_or_decline () : scenario =
    { name = "user_verification_requires_the_app_even_when_policy_would_approve_or_decline"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "Ok"; "Some"; "approved_response"; "verification_fixture"; "clone"; "spawn"; "sender"; "Number"; "json"; "into"; "recv"; "unwrap"; "ElicitationRequest"; "load"; "String"; "resolve"; "is_err" ];
      steps = [ (Panic, "\"expected typed elicitation\"");
        (Assert_eq, "request.request, ElicitationRequest::UserVerification { meta: Some(json!({\"example/display\": {\"label\": \"Operation\"}})), title: \"Approve purchase\".into(), description: \"Pay $200\".into(), challenge: \"AQID\".into(), }");
        (Assert_eq, "reviewer.calls.load(Relaxed), 0");
        (Panic, "\"expected routed request id\"");
        (Assert_eq, "pending.await.unwrap().unwrap(), proof");
        (Assert, "manager .router .resolve(request.server_name, RequestId::String(id.into()), proof) .await .is_err()") ] }
  let user_verification_cancels_when_no_app_can_receive_the_request () : scenario =
    { name = "user_verification_cancels_when_no_app_can_receive_the_request"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "verification_fixture"; "make_sender"; "unscoped"; "into"; "new"; "to_string"; "json"; "sender"; "Number"; "unwrap"; "Some" ];
      steps = [ (Assert_eq, "sender( RequestId::Number(7), Elicitation::UserVerification { meta: None, title: \"Approve\".into(), description: String::new(), challenge: \"AQID\".into(), } ) .await .unwrap(), ElicitationResponse { action: ElicitationAction::Cancel, content: None, meta: Some(json!({\"openai/userVerificationReason\": \"approvalUnavailable\"})) },") ] }
  let user_verification_cancels_for_an_event_receiver_without_host_activation () : scenario =
    { name = "user_verification_cancels_for_an_event_receiver_without_host_activation"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "verification_fixture"; "bounded"; "make_sender"; "unscoped"; "into"; "Some"; "default"; "timeout"; "from_secs"; "sender"; "Number"; "new"; "expect"; "unwrap"; "json"; "try_recv"; "is_err"; "lock"; "is_empty" ];
      steps = [ (Expect, "an inactive host must not wait for a response");
        (Assert_eq, "response, ElicitationResponse { action: ElicitationAction::Cancel, content: None, meta: Some(json!({\"openai/userVerificationReason\": \"approvalUnavailable\"})), },");
        (Assert, "events.try_recv().is_err()");
        (Assert, "manager.router.requests.lock().unwrap().pending.is_empty()") ] }
  let user_verification_drops_pending_response_when_the_request_is_cancelled () : scenario =
    { name = "user_verification_drops_pending_response_when_the_request_is_cancelled"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "verification_fixture"; "new"; "clone"; "lock"; "unwrap"; "as_mut"; "Some"; "fetch_add"; "LifecycleRegistration"; "spawn"; "sender"; "Number"; "into"; "recv"; "load"; "abort"; "unwrap_err"; "is_cancelled"; "is_empty" ];
      steps = [ (Assert_eq, "active_elicitations.load(Relaxed), 1");
        (Assert, "pending.await.unwrap_err().is_cancelled()");
        (Assert, "manager.router.requests.lock().unwrap().pending.is_empty()");
        (Assert_eq, "active_elicitations.load(Relaxed), 0") ] }
  let user_verification_rejects_attached_servers_even_if_they_use_the_plugin_service_name () : scenario =
    { name = "user_verification_rejects_attached_servers_even_if_they_use_the_plugin_service_name"; source = "codex-mcp/src/elicitation_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "verification_fixture"; "lock"; "unwrap"; "make_mut"; "as_mut"; "builder"; "register"; "from_config"; "into"; "codex_apps_mcp_server_config"; "build"; "bounded"; "make_sender"; "unscoped"; "Some"; "new"; "to_string"; "json"; "sender"; "Number" ];
      steps = [ (Assert_eq, "sender( RequestId::Number(7), Elicitation::UserVerification { meta: None, title: \"Approve\".into(), description: String::new(), challenge: \"AQID\".into() } ) .await .unwrap(), ElicitationResponse { action: ElicitationAction::Cancel, content: None, meta: Some(json!({\"openai/userVerificationReason\": \"approvalUnavailable\"})) },");
        (Assert, "events.try_recv().is_err()") ] }
end

module CodexMcpSrcAuthChangesTests = struct
  let on_custom_notification () : scenario =
    { name = "on_custom_notification"; source = "codex-mcp/src/auth_changes_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "send"; "json"; "unwrap" ];
      steps = [] }
  let auth_notifications_require_opt_in_and_follow_client_lifetime () : scenario =
    { name = "auth_notifications_require_opt_in_and_follow_client_lifetime"; source = "codex-mcp/src/auth_changes_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "channel"; "new"; "new_in_process_client"; "NotificationServer"; "initialize"; "default"; "Some"; "bail"; "boxed"; "start"; "clone"; "is_none"; "to_string"; "into"; "try_recv"; "Err"; "unwrap"; "timeout"; "recv"; "json" ];
      steps = [ (Assert, "start(Arc::clone(&client), &capabilities, Some(receiver.clone())) .await? .is_none()");
        (Assert, "start(Arc::clone(&client), &capabilities, None) .await? .is_none()");
        (Assert_eq, "received.try_recv(), Err(mpsc::error::TryRecvError::Empty)");
        (Assert_eq, "timeout(SEND_TIMEOUT, received.recv()).await?, Some( json!({\"method\": NOTIFICATION, \"params\": {\"_meta\": {}, \"generation\": 0, \"ownerGeneration\": 0}}) ),");
        (Assert_eq, "timeout(SEND_TIMEOUT, received.recv()).await?, Some( json!({\"method\": NOTIFICATION, \"params\": {\"_meta\": {}, \"generation\": 1, \"ownerGeneration\": 0}}) ),");
        (Assert_eq, "timeout(SEND_TIMEOUT, received.recv()).await?, Some( json!({\"method\": NOTIFICATION, \"params\": {\"_meta\": {}, \"generation\": 3, \"ownerGeneration\": 2}}) ),") ] }
end

module CodexMcpSrcAuthElicitation = struct
  let auth_failure_result () : scenario =
    { name = "auth_failure_result"; source = "codex-mcp/src/auth_elicitation.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json"; "Some" ];
      steps = [] }
  let parses_auth_failure_from_trusted_connector_metadata () : scenario =
    { name = "parses_auth_failure_from_trusted_connector_metadata"; source = "codex-mcp/src/auth_elicitation.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "connector_auth_failure_from_tool_result"; "auth_failure_result"; "Some"; "to_string" ];
      steps = [ (Assert_eq, "connector_auth_failure_from_tool_result( &auth_failure_result(), Some(\"connector_calendar\"), Some(\"Google Calendar\"), Some(\"https://chatgpt.com/apps/google-calendar/connector_calendar\".to_string()), ), Some(CodexAppsConnectorAuthFailure { connector_id: \"connector_calendar\".to_string(), connector_name: \"Google Calendar\".to_string(), install_url: \"https://chatgpt.com/apps/google-calendar/connector_calendar\" .to_string(), auth_reason: Some(\"reauthentication_required\".to_string()), link_id: Some(\"link_123\".to_string()), error_code: Some(\"UNAUTHORIZED\".to_string()), error_http_status_code: Some(401), error_action: Some(\"TRIGGER_REAUTHENTICATION\".to_string()), })") ] }
  let rejects_missing_or_mismatched_connector_ids () : scenario =
    { name = "rejects_missing_or_mismatched_connector_ids"; source = "codex-mcp/src/auth_elicitation.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "connector_auth_failure_from_tool_result"; "auth_failure_result"; "Some"; "to_string" ];
      steps = [ (Assert_eq, "connector_auth_failure_from_tool_result( &auth_failure_result(), None, Some(\"Google Calendar\"), Some(\"https://chatgpt.com/apps/google-calendar/connector_calendar\".to_string()), ), None");
        (Assert_eq, "connector_auth_failure_from_tool_result( &auth_failure_result(), Some(\"connector_drive\"), Some(\"Google Drive\"), Some(\"https://chatgpt.com/apps/google-drive/connector_drive\".to_string()), ), None") ] }
  let detects_auth_failure_without_an_install_url () : scenario =
    { name = "detects_auth_failure_without_an_install_url"; source = "codex-mcp/src/auth_elicitation.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "auth_failure_result"; "is_connector_auth_failure_from_tool_result"; "Some"; "connector_auth_failure_from_tool_result" ];
      steps = [ (Assert_eq, "is_connector_auth_failure_from_tool_result(&result, Some(\"connector_calendar\")), true");
        (Assert_eq, "connector_auth_failure_from_tool_result( &result, Some(\"connector_calendar\"), Some(\"Google Calendar\"), None, ), None") ] }
  let auth_failure_detection_requires_trusted_connector_identity_and_auth_flag () : scenario =
    { name = "auth_failure_detection_requires_trusted_connector_identity_and_auth_flag"; source = "codex-mcp/src/auth_elicitation.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "auth_failure_result"; "is_connector_auth_failure_from_tool_result"; "Some"; "clone"; "as_mut"; "expect"; "Bool" ];
      steps = [ (Assert_eq, "is_connector_auth_failure_from_tool_result(&result, None), false");
        (Assert_eq, "is_connector_auth_failure_from_tool_result(&result, Some(\"connector_drive\")), false");
        (Expect, "auth metadata");
        (Assert_eq, "is_connector_auth_failure_from_tool_result(&ordinary_error, Some(\"connector_calendar\"),), false");
        (Assert_eq, "is_connector_auth_failure_from_tool_result( &successful_result, Some(\"connector_calendar\"), ), false") ] }
  let detects_each_supported_connector_auth_reason () : scenario =
    { name = "detects_each_supported_connector_auth_reason"; source = "codex-mcp/src/auth_elicitation.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "auth_failure_result"; "as_mut"; "expect"; "String"; "to_string"; "is_connector_auth_failure_from_tool_result"; "Some" ];
      steps = [ (Expect, "auth metadata");
        (Assert_eq, "is_connector_auth_failure_from_tool_result(&result, Some(\"connector_calendar\")), true") ] }
  let builds_url_elicitation_payload () : scenario =
    { name = "builds_url_elicitation_payload"; source = "codex-mcp/src/auth_elicitation.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "connector_auth_failure_from_tool_result"; "auth_failure_result"; "Some"; "to_string"; "expect"; "build_auth_elicitation"; "json" ];
      steps = [ (Expect, "auth failure");
        (Assert_eq, "build_auth_elicitation(\"call_123\", &auth_failure), CodexAppsAuthElicitation { meta: serde_json::json!({ MCP_TOOL_CODEX_APPS_META_KEY: { CONNECTOR_AUTH_FAILURE_META_KEY: { CONNECTOR_AUTH_FAILURE_IS_AUTH_FAILURE_KEY: true, CONNECTOR_AUTH_FAILURE_CONNECTOR_ID_KEY: \"connector_calendar\", \"connector_name\": \"Google Calendar\", \"install_url\": \"https://chatgpt.com/apps/google-calendar/connector_calendar\", CONNECTOR_AUTH_FAILURE_AUTH_REASON_KEY: \"reauthentication_required\", CONNECTOR_AUTH_FAILURE_LINK_ID_KEY: \"link_123\", CONNECTOR_AUTH_FAILURE_ERROR_CODE_KEY: \"UNAUTHORIZED\", CONNECTOR_AUTH_FAILURE_ERROR_HTTP_STATUS_CODE_KEY: 401, CONNECTOR_AUTH_FAILURE_ERROR_ACTION_KEY: \"TRIGGER_REAUTHENTICATION\", }, }, }), message: \"Reconnect Google Calendar on ChatGPT to restore access for this request.\" .to_string(), url: \"https://chatgpt.com/apps/google-calendar/connector_calendar\".to_string(), elicitation_id: \"codex_apps_auth_call_123\".to_string(), }") ] }
  let builds_auth_elicitation_plan () : scenario =
    { name = "builds_auth_elicitation_plan"; source = "codex-mcp/src/auth_elicitation.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "build_auth_elicitation_plan"; "auth_failure_result"; "Some"; "to_string"; "expect" ];
      steps = [ (Expect, "auth elicitation plan");
        (Assert_eq, "plan.auth_failure.connector_name, \"Google Calendar\"");
        (Assert_eq, "plan.elicitation.elicitation_id, \"codex_apps_auth_call_123\"") ] }
end

module CodexMcpSrcAuthTests = struct
  let deferred_connection_keeps_runtime_source_and_captured_account_policy () : scenario =
    { name = "deferred_connection_keeps_runtime_source_and_captured_account_policy"; source = "codex-mcp/src/auth_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "start"; "given"; "path"; "respond_with"; "new"; "set_body_json"; "json"; "mount"; "tempdir"; "encode"; "to_string"; "from_external_chatgpt_tokens"; "unwrap"; "oauth"; "RotatingAuth"; "clone"; "default"; "policy"; "with_network_policy"; "to_path_buf" ];
      steps = [ (Assert, "controller.publish(policy.revision(), DestinationPolicy::Unrestricted)");
        (Assert, "server.received_requests().await.unwrap().is_empty()");
        (Expect, "unsupported OpenAI destination must fail before registration");
        (Assert, "error .downcast_ref::<codex_protocol::error::CodexErr>() .is_some_and(|error| matches!( error.details(), codex_protocol::error::CodexErrorDetails::UnsupportedOperation(_) ))");
        (Assert, "server.received_requests().await.unwrap().is_empty()");
        (Assert_ne, "first[assertion_header], second[assertion_header]");
        (Assert_eq, "first[\"authorization\"], format!(\"Bearer {}\", initial.get_token()?)");
        (Assert_eq, "second[\"authorization\"], format!(\"Bearer {}\", refreshed.get_token()?)");
        (Assert_eq, "client.http_request(request()).await?.status, 200");
        (Assert, "controller.publish(policy.revision(), DestinationPolicy::Unrestricted)");
        (Assert, "client.http_request(request()).await.is_err()");
        (Assert_eq, "current_context .local_http_client() .http_request(request()) .await? .status, 200");
        (Assert_eq, "requests .iter() .filter(|request| request.url.path() == \"/agent/register\") .count(), 1");
        (Assert, "provider.resolve(&Default::default()).await.is_err()");
        (Assert_eq, "requests .iter() .filter(|request| request.url.path() == \"/mcp\") .count(), 2") ] }
  let request_auth_rejects_a_new_owner_on_an_existing_session () : scenario =
    { name = "request_auth_rejects_a_new_owner_on_an_existing_session"; source = "codex-mcp/src/auth_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "ChangingOwner"; "Some"; "clone"; "bind"; "needs_owner_refresh"; "lock"; "expect"; "matches"; "apply_auth_headers"; "Err"; "Build" ];
      steps = [ (Assert, "!session.needs_owner_refresh()");
        (Expect, "test owner lock should be available");
        (Assert, "matches!( session.apply_auth_headers(HeaderMap::new()).await, Err(AuthError::Build(message)) if message == \"MCP request auth owner changed\" )") ] }
  let request_auth_requires_a_bound_owner () : scenario =
    { name = "request_auth_requires_a_bound_owner"; source = "codex-mcp/src/auth_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "ChangingOwner"; "clone"; "bind"; "needs_owner_refresh"; "lock"; "expect"; "Some"; "matches"; "apply_auth_headers"; "Err"; "Build"; "Ok" ];
      steps = [ (Assert, "!session.needs_owner_refresh()");
        (Expect, "test owner lock should be available");
        (Assert, "session.needs_owner_refresh()");
        (Assert, "matches!( session.apply_auth_headers(HeaderMap::new()).await, Err(AuthError::Build(message)) if message == \"test owner is unavailable\" )");
        (Assert_eq, "headers[\"x-test-actor\"], \"alice\"") ] }
end

module CodexMcpSrcMcpAuth = struct
  let callback_resolution_preserves_registered_and_legacy_clients () : scenario =
    { name = "callback_resolution_preserves_registered_and_legacy_clients"; source = "codex-mcp/src/mcp/auth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "from_value"; "json"; "resolve_oauth_callback"; "as_deref"; "Ok" ];
      steps = [ (Assert_eq, "resolve_oauth_callback(&server, \"https://mcp.example.com/mcp\", global_callback)? .as_deref(), expected_callback") ] }
  let resolve_oauth_scopes_prefers_explicit () : scenario =
    { name = "resolve_oauth_scopes_prefers_explicit"; source = "codex-mcp/src/mcp/auth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "resolve_oauth_scopes"; "Some"; "to_string" ];
      steps = [ (Assert_eq, "resolved, ResolvedMcpOAuthScopes { scopes: vec![\"explicit\".to_string()], source: McpOAuthScopesSource::Explicit, }") ] }
  let resolve_oauth_scopes_prefers_configured_over_discovered () : scenario =
    { name = "resolve_oauth_scopes_prefers_configured_over_discovered"; source = "codex-mcp/src/mcp/auth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "resolve_oauth_scopes"; "Some"; "to_string" ];
      steps = [ (Assert_eq, "resolved, ResolvedMcpOAuthScopes { scopes: vec![\"configured\".to_string()], source: McpOAuthScopesSource::Configured, }") ] }
  let resolve_oauth_scopes_uses_discovered_when_needed () : scenario =
    { name = "resolve_oauth_scopes_uses_discovered_when_needed"; source = "codex-mcp/src/mcp/auth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "resolve_oauth_scopes"; "Some"; "to_string" ];
      steps = [ (Assert_eq, "resolved, ResolvedMcpOAuthScopes { scopes: vec![\"discovered\".to_string()], source: McpOAuthScopesSource::Discovered, }") ] }
  let resolve_oauth_scopes_preserves_explicitly_empty_configured_scopes () : scenario =
    { name = "resolve_oauth_scopes_preserves_explicitly_empty_configured_scopes"; source = "codex-mcp/src/mcp/auth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "resolve_oauth_scopes"; "Some"; "new"; "into" ];
      steps = [ (Assert_eq, "resolved, ResolvedMcpOAuthScopes { scopes: Vec::new(), source: McpOAuthScopesSource::Configured, }") ] }
  let resolve_oauth_scopes_falls_back_to_empty () : scenario =
    { name = "resolve_oauth_scopes_falls_back_to_empty"; source = "codex-mcp/src/mcp/auth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "resolve_oauth_scopes"; "new" ];
      steps = [ (Assert_eq, "resolved, ResolvedMcpOAuthScopes { scopes: Vec::new(), source: McpOAuthScopesSource::Empty, }") ] }
  let should_retry_without_scopes_only_for_discovered_provider_errors () : scenario =
    { name = "should_retry_without_scopes_only_for_discovered_provider_errors"; source = "codex-mcp/src/mcp/auth.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "anyhow"; "new"; "Some"; "should_retry_without_scopes" ];
      steps = [ (Assert, "should_retry_without_scopes(&discovered, &provider_error)");
        (Assert, "!should_retry_without_scopes(&configured, &provider_error)");
        (Assert, "!should_retry_without_scopes( &discovered, &anyhow!(\"timed out waiting for OAuth callback\"), )") ] }
end

module CodexMcpSrcMcpModTests = struct
  let ema_auth_statuses_do_not_wait_for_account_refresh () : scenario =
    { name = "ema_auth_statuses_do_not_wait_for_account_refresh"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "to_vec"; "json"; "shared"; "to_path_buf"; "default"; "transport_default_auth_route_config"; "auth_cached"; "context"; "lease_account_oauth_grant"; "new"; "from_value"; "resolve_ema_registration"; "into"; "map_err"; "insert"; "unscoped"; "from_host_config" ];
      steps = [ (Assert_eq, "statuses .into_iter() .map(|(name, entry)| (name, entry.auth_state)) .collect::<HashMap<_, _>>(), HashMap::from([ (McpServerKey::unscoped(\"first\"), McpAuthState::BearerToken), (McpServerKey::unscoped(\"second\"), McpAuthState::BearerToken), ]),") ] }
  let status_snapshot_only_downgrades_oauth_and_ema_authentication_failures () : scenario =
    { name = "status_snapshot_only_downgrades_oauth_and_ema_authentication_failures"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "to_string"; "empty"; "new"; "Some"; "clone"; "anyhow"; "into"; "create_ready_async_managed_client"; "ready"; "Err"; "boxed"; "shared"; "insert_test_client"; "insert"; "unscoped"; "starts_with"; "then"; "from_value"; "json"; "expect" ];
      steps = [ (Expect, "EMA config");
        (Assert_eq, "snapshot.auth_statuses, HashMap::from( [ (\"oauth-failed\", McpAuthStatus::NotLoggedIn), (\"oauth-ready\", McpAuthStatus::OAuth), (\"oauth-provider-error\", McpAuthStatus::OAuth), (\"ema-failed\", McpAuthStatus::NotLoggedIn), (\"ema-ready\", McpAuthStatus::BearerToken), (\"ema-provider-error\", McpAuthStatus::BearerToken), (\"bearer\", McpAuthStatus::BearerToken), ] .map(|(name, status)| (McpServerKey::unscoped(name), status)), ),") ] }
  let ema_catalog_allows_only_configured_servers_without_widening_policy () : scenario =
    { name = "ema_catalog_allows_only_configured_servers_without_widening_policy"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_value"; "json"; "unwrap"; "agent_plugin"; "into"; "builder"; "register"; "from_config"; "clone"; "from_plugin"; "from_selected_plugin"; "test_mcp_config"; "new"; "Some"; "default"; "enable_ema"; "build_with_environment_authority"; "Restricted"; "effective_mcp_servers"; "unscoped" ];
      steps = [ (Assert_eq, "servers[&key].enabled(), eligible && !denied, \"{name}\"");
        (Assert_eq, "servers[&key].config().oauth_idp(), eligible.then_some(&idp)");
        (Assert_eq, "servers[&key].config().auth, McpServerAuth::EmaAuth") ] }
  let qualified_mcp_tool_name_prefix_sanitizes_server_names_without_lowercasing () : scenario =
    { name = "qualified_mcp_tool_name_prefix_sanitizes_server_names_without_lowercasing"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "qualified_mcp_tool_name_prefix"; "to_string" ];
      steps = [ (Assert_eq, "qualified_mcp_tool_name_prefix(\"Some-Server\"), \"mcp__Some_Server__\".to_string()") ] }
  let mcp_server_permissions_handle_unattached_and_threadless_servers () : scenario =
    { name = "mcp_server_permissions_handle_unattached_and_threadless_servers"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "test_mcp_config"; "new"; "codex_apps_mcp_server_config"; "to_string"; "clone"; "builder"; "register"; "from_config"; "from_selected_plugin"; "build"; "effective_mcp_servers"; "in_environment"; "permission_profile_for_server"; "set_server_permissions"; "empty"; "Some"; "unscoped"; "for_threadless_operations"; "default" ];
      steps = [ (Assert_eq, "config.permission_profile_for_server(&selected_key), None");
        (Assert_eq, "config.permission_profile_for_server(&selected_key), Some(&PermissionProfile::Disabled)");
        (Assert_eq, "config.permission_profile_for_server(&McpServerKey::unscoped(\"missing\")), None");
        (Assert_eq, "config.permission_profile_for_server(&selected_key), Some(&PermissionProfile::default())") ] }
  let mcp_prompt_auto_approval_honors_unrestricted_managed_profiles () : scenario =
    { name = "mcp_prompt_auto_approval_honors_unrestricted_managed_profiles"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "mcp_permission_prompt_is_auto_approved"; "default"; "read_only" ];
      steps = [ (Assert, "mcp_permission_prompt_is_auto_approved( AskForApproval::Never, &PermissionProfile::Managed { file_system: ManagedFileSystemPermissions::Unrestricted, network: NetworkSandboxPolicy::Enabled, }, McpPermissionPromptAutoApproveContext::default(), )");
        (Assert, "mcp_permission_prompt_is_auto_approved( AskForApproval::Never, &PermissionProfile::Managed { file_system: ManagedFileSystemPermissions::Unrestricted, network: NetworkSandboxPolicy::Restricted, }, McpPermissionPromptAutoApproveContext::default(), )");
        (Assert, "!mcp_permission_prompt_is_auto_approved( AskForApproval::Never, &PermissionProfile::read_only(), McpPermissionPromptAutoApproveContext::default(), )");
        (Assert, "!mcp_permission_prompt_is_auto_approved( AskForApproval::OnRequest, &PermissionProfile::Managed { file_system: ManagedFileSystemPermissions::Unrestricted, network: NetworkSandboxPolicy::Enabled, }, McpPermissionPromptAutoApproveContext::default(), )") ] }
  let mcp_prompt_auto_approval_honors_approved_tools_in_all_permission_modes () : scenario =
    { name = "mcp_prompt_auto_approval_honors_approved_tools_in_all_permission_modes"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Granular"; "mcp_permission_prompt_is_auto_approved"; "read_only"; "Some" ];
      steps = [ (Assert, "mcp_permission_prompt_is_auto_approved( approval_policy, &PermissionProfile::read_only(), McpPermissionPromptAutoApproveContext { tool_approval_mode: Some(AppToolApproval::Approve), }, )");
        (Assert, "!mcp_permission_prompt_is_auto_approved( AskForApproval::OnRequest, &PermissionProfile::read_only(), McpPermissionPromptAutoApproveContext { tool_approval_mode: Some(AppToolApproval::Auto), }, )") ] }
  let tool_plugin_context_collects_app_and_mcp_sources () : scenario =
    { name = "tool_plugin_context_collects_app_and_mcp_sources"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "in_environment"; "test_mcp_config"; "new"; "builder"; "register"; "from_plugin"; "to_string"; "codex_apps_mcp_server_config"; "build"; "from_plugin_capability_summaries"; "AppConnectorId"; "default"; "tool_plugin_context"; "from"; "clone"; "plugin_id_for_server"; "Some"; "unscoped" ];
      steps = [ (Assert_eq, "provenance, ToolPluginContext { disabled_connector_ids: HashSet::new(), plugin_display_names_by_connector_id: HashMap::from([ ( \"connector_example\".to_string(), vec![\"alpha-plugin\".to_string(), \"beta-plugin\".to_string()], ), ( \"connector_gmail\".to_string(), vec![\"beta-plugin\".to_string()], ), ]), plugin_display_names_by_server: HashMap::from([( alpha_key.clone(), vec![\"alpha-plugin\".to_string()], )]), plugin_ids_by_server: HashMap::from([(alpha_key.clone(), \"alpha@test\".to_string(),)]), selected_plugin_server_keys: HashSet::new(), }");
        (Assert_eq, "provenance.plugin_id_for_server(&alpha_key), Some(\"alpha@test\")");
        (Assert_eq, "provenance.plugin_id_for_server(&McpServerKey::unscoped(\"beta\")), None") ] }
  let selected_plugin_attribution_does_not_join_an_unrelated_local_summary () : scenario =
    { name = "selected_plugin_attribution_does_not_join_an_unrelated_local_summary"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "in_environment"; "test_mcp_config"; "new"; "builder"; "register"; "from_selected_plugin"; "to_string"; "codex_apps_mcp_server_config"; "build"; "from_plugin_capability_summaries"; "default"; "tool_plugin_context"; "from"; "clone"; "is_selected_plugin_server" ];
      steps = [ (Assert_eq, "provenance, ToolPluginContext { disabled_connector_ids: HashSet::new(), plugin_display_names_by_connector_id: HashMap::new(), plugin_display_names_by_server: HashMap::from([( key.clone(), vec![\"Executor GitHub\".to_string()], )]), plugin_ids_by_server: HashMap::from([(key.clone(), \"shared-plugin-id\".to_string(),)]), selected_plugin_server_keys: HashSet::from([key.clone()]), }");
        (Assert, "provenance.is_selected_plugin_server(&key)") ] }
  let codex_apps_mcp_url_for_base_url_uses_plugin_service_paths () : scenario =
    { name = "codex_apps_mcp_url_for_base_url_uses_plugin_service_paths"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "codex_apps_mcp_url_for_base_url" ];
      steps = [ (Assert_eq, "codex_apps_mcp_url_for_base_url(\"https://chatgpt.com/backend-api\"), \"https://chatgpt.com/backend-api/ps/mcp\"");
        (Assert_eq, "codex_apps_mcp_url_for_base_url(\"https://chat.openai.com\"), \"https://chat.openai.com/backend-api/ps/mcp\"");
        (Assert_eq, "codex_apps_mcp_url_for_base_url(\"https://gov.chatgpt.com/backend-api/\"), \"https://gov.chatgpt.com/backend-api/ps/mcp\"");
        (Assert_eq, "codex_apps_mcp_url_for_base_url(\"http://localhost:8080/api/codex\"), \"http://localhost:8080/api/codex/ps/mcp\"");
        (Assert_eq, "codex_apps_mcp_url_for_base_url(\"http://localhost:8080\"), \"http://localhost:8080/api/codex/ps/mcp\"") ] }
  let codex_apps_server_config_uses_plugin_service_path () : scenario =
    { name = "codex_apps_server_config_uses_plugin_service_path"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "codex_apps_mcp_server_config" ];
      steps = [ (Panic, "\"expected streamable http transport for codex apps\"");
        (Assert_eq, "url, \"https://chatgpt.com/backend-api/ps/mcp\"") ] }
  let codex_apps_server_config_forwards_thread_originator_header () : scenario =
    { name = "codex_apps_server_config_forwards_thread_originator_header"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "codex_apps_mcp_server_config"; "Some"; "from"; "to_string"; "is_none" ];
      steps = [ (Assert_eq, "http_headers, &Some(HashMap::from([ (\"originator\".to_string(), \"thread_originator\".to_string()), (\"X-OpenAI-Product-Sku\".to_string(), \"codex\".to_string()), ]))");
        (Assert, "env_http_headers.is_none()");
        (Panic, "\"expected streamable http transport, got {other:?}\"") ] }
  let codex_apps_server_config_sets_product_sku_header () : scenario =
    { name = "codex_apps_server_config_sets_product_sku_header"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "codex_apps_mcp_server_config"; "from"; "to_string"; "is_none" ];
      steps = [ (Assert_eq, "http_headers, &Some(HashMap::from([( \"X-OpenAI-Product-Sku\".to_string(), expected_product_sku.to_string(), )]))");
        (Assert, "env_http_headers.is_none()");
        (Panic, "\"expected streamable http transport, got {other:?}\"") ] }
  let codex_apps_server_config_forwards_originator_and_configured_product_sku_headers () : scenario =
    { name = "codex_apps_server_config_forwards_originator_and_configured_product_sku_headers"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "codex_apps_mcp_server_config"; "Some"; "from"; "to_string"; "is_none" ];
      steps = [ (Assert_eq, "http_headers, &Some(HashMap::from([ (\"originator\".to_string(), \"thread_originator\".to_string()), (\"X-OpenAI-Product-Sku\".to_string(), \"tpp\".to_string()), ]))");
        (Assert, "env_http_headers.is_none()");
        (Panic, "\"expected streamable http transport, got {other:?}\"") ] }
  let effective_mcp_servers_preserve_executor_credential_policy () : scenario =
    { name = "effective_mcp_servers_preserve_executor_credential_policy"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "test_mcp_config"; "new"; "from_value"; "json"; "expect"; "builder"; "register"; "from_executor_config"; "to_string"; "clone"; "from_config"; "build"; "effective_mcp_servers"; "in_environment"; "credential_policy"; "unscoped" ];
      steps = [ (Expect, "valid MCP server config");
        (Assert_eq, "effective[&McpServerKey::in_environment(\"remote\", \"executor\")].credential_policy(), McpCredentialPolicy::ExecutorOnly,");
        (Assert_eq, "effective[&McpServerKey::unscoped(\"host\")].credential_policy(), McpCredentialPolicy::HostFallbackAllowed,") ] }
  let effective_mcp_servers_preserve_chatgpt_auth_for_trusted_origins () : scenario =
    { name = "effective_mcp_servers_preserve_chatgpt_auth_for_trusted_origins"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "test_mcp_config"; "new"; "to_string"; "codex_apps_mcp_server_config"; "builder"; "register"; "from_config"; "build"; "effective_mcp_servers"; "unscoped"; "config" ];
      steps = [ (Assert_eq, "effective[&McpServerKey::unscoped(\"trusted\")].config().auth, McpServerAuth::ChatGpt, \"backend {base_url}, server {server_url}\",") ] }
  let effective_mcp_servers_reject_untrusted_origins_for_chatgpt_auth () : scenario =
    { name = "effective_mcp_servers_reject_untrusted_origins_for_chatgpt_auth"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "test_mcp_config"; "new"; "to_string"; "codex_apps_mcp_server_config"; "builder"; "register"; "from_config"; "build"; "effective_mcp_servers"; "unscoped"; "config" ];
      steps = [ (Assert_eq, "effective[&McpServerKey::unscoped(\"untrusted\")] .config() .auth, McpServerAuth::OAuth, \"server {url}\",") ] }
  let effective_mcp_servers_preserve_runtime_servers () : scenario =
    { name = "effective_mcp_servers_preserve_runtime_servers"; source = "codex-mcp/src/mcp/mod_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "expect"; "test_mcp_config"; "path"; "to_path_buf"; "create_dummy_chatgpt_auth_for_testing"; "builder"; "register"; "from_config"; "to_string"; "default"; "new"; "codex_apps_mcp_server_config"; "as_deref"; "build"; "effective_mcp_servers"; "Some"; "get"; "unscoped"; "config" ];
      steps = [ (Expect, "tempdir");
        (Expect, "user server should exist");
        (Expect, "configured server should exist");
        (Expect, "codex apps server should exist");
        (Assert_eq, "url, \"https://user.example/mcp\"");
        (Panic, "\"expected streamable http transport, got {other:?}\"");
        (Assert_eq, "url, \"https://docs.example/mcp\"");
        (Panic, "\"expected streamable http transport, got {other:?}\"");
        (Assert_eq, "url, \"https://chatgpt.com/backend-api/ps/mcp\"");
        (Panic, "\"expected streamable http transport, got {other:?}\"");
        (Assert, "effective_mcp_servers(&config, None).is_empty()") ] }
end

module CodexMcpSrcRmcpClient = struct
  let discovery_tags_follow_session_default_and_transport () : scenario =
    { name = "discovery_tags_follow_session_default_and_transport"; source = "codex-mcp/src/rmcp_client.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_value"; "json"; "discovery_tags"; "Ok" ];
      steps = [ (Assert_eq, "discovery_tags(mode, config), [(\"protocol_flag_enabled\", enabled), (\"transport\", transport)]") ] }
  let failed_startup_timing_does_not_describe_a_recovered_connection () : scenario =
    { name = "failed_startup_timing_does_not_describe_a_recovered_connection"; source = "codex-mcp/src/rmcp_client.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Err"; "from"; "anyhow"; "new"; "now"; "duration_ms_for" ];
      steps = [ (Assert_eq, "measurement.duration_ms_for(&McpStartupStatus::Ready), None") ] }
  let startup_outcome_error_identifies_authentication_required () : scenario =
    { name = "startup_outcome_error_identifies_authentication_required"; source = "codex-mcp/src/rmcp_client.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "context"; "from"; "is_authentication_required" ];
      steps = [ (Assert, "error.is_authentication_required()") ] }
  let missing_server_implementation_uses_configured_server_name () : scenario =
    { name = "missing_server_implementation_uses_configured_server_name"; source = "codex-mcp/src/rmcp_client.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "mcp_server_info_from_implementation"; "to_string"; "new" ];
      steps = [ (Assert_eq, "mcp_server_info_from_implementation(\"configured-server\", None), McpServerInfo { name: \"configured-server\".to_string(), title: None, version: String::new(), description: None, icons: None, website_url: None, }") ] }
  let advertised_server_implementation_takes_precedence_over_configured_name () : scenario =
    { name = "advertised_server_implementation_takes_precedence_over_configured_name"; source = "codex-mcp/src/rmcp_client.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "mcp_server_info_from_implementation"; "Some"; "new"; "with_title"; "with_description"; "with_website_url"; "to_string" ];
      steps = [ (Assert_eq, "mcp_server_info_from_implementation( \"configured-server\", Some( Implementation::new(\"advertised-server\", \"1.2.3\") .with_title(\"Advertised server\") .with_description(\"Advertised description\") .with_website_url(\"https://example.com\"), ), ), McpServerInfo { name: \"advertised-server\".to_string(), title: Some(\"Advertised server\".to_string()), version: \"1.2.3\".to_string(), description: Some(\"Advertised description\".to_string()), icons: None, website_url: Some(\"https://example.com\".to_string()), }") ] }
  let mcp_initialize_advertises_client_extensions () : scenario =
    { name = "mcp_initialize_advertises_client_extensions"; source = "codex-mcp/src/rmcp_client.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "mcp_initialize_request_params"; "default"; "json"; "new"; "to_string"; "clone"; "Some"; "from"; "as_object"; "cloned"; "expect" ];
      steps = [ (Assert_eq, "unsupported.capabilities.extensions, None");
        (Assert_eq, "unsupported.capabilities.experimental, None");
        (Assert_eq, "supported.capabilities.experimental, Some(BTreeMap::from([( MCP_NETWORK_POLICY_META_CAPABILITY.to_string(), JsonObject::new() )])),");
        (Assert_eq, "supported.capabilities.extensions, Some(BTreeMap::from([ (OPENAI_FORM_EXTENSION_ID.to_string(), JsonObject::new()), ( MCP_APP_UI_EXTENSION_ID.to_string(), app_ui.as_object().cloned().expect(\"app UI settings\"), ), ]))");
        (Expect, "app UI settings") ] }
  let tool_with_connector_meta () : scenario =
    { name = "tool_with_connector_meta"; source = "codex-mcp/src/rmcp_client.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "with_meta"; "MetaObject"; "json"; "as_object"; "expect"; "clone" ];
      steps = [ (Expect, "object") ] }
  let custom_mcp_connector_metadata_is_stripped () : scenario =
    { name = "custom_mcp_connector_metadata_is_stripped"; source = "codex-mcp/src/rmcp_client.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tool_with_connector_meta"; "strip_untrusted_connector_meta"; "as_ref"; "expect"; "contains_key"; "get"; "and_then"; "as_str"; "Some" ];
      steps = [ (Expect, "meta");
        (Assert, "!meta.0.contains_key(key), \"{key} should be stripped\"");
        (Assert, "meta.0.contains_key(\"connectorFutureField\")");
        (Assert, "meta.0.contains_key(\"CONNECTOR_UPPERCASE\")");
        (Assert, "meta.0.contains_key(\"openai/fileParams\")");
        (Assert_eq, "meta.0.get(\"custom\").and_then(|value| value.as_str()), Some(\"kept\")") ] }
  let codex_apps_connector_metadata_is_preserved () : scenario =
    { name = "codex_apps_connector_metadata_is_preserved"; source = "codex-mcp/src/rmcp_client.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tool_with_connector_meta"; "clone"; "codex_apps_tool_info_from_listed_tool"; "Some"; "to_string"; "unscoped"; "new"; "json"; "expect"; "to_value"; "in_environment" ];
      steps = [ (Assert_eq, "tool_info, expected");
        (Assert_eq, "serde_json::from_value::<ToolInfo>(cached.clone()).expect(\"read legacy cached tool\"), expected,");
        (Expect, "read legacy cached tool");
        (Assert_eq, "serde_json::to_value(&tool_info).expect(\"serialize unscoped tool\"), cached,");
        (Expect, "serialize unscoped tool");
        (Assert_eq, "serde_json::from_value::<ToolInfo>(cached.clone()).expect(\"read scoped cached tool\"), scoped,");
        (Expect, "read scoped cached tool");
        (Assert_eq, "serde_json::to_value(scoped).expect(\"serialize scoped tool\"), cached");
        (Expect, "serialize scoped tool") ] }
end

module CodexMcpSrcRmcpClientAppsStartupTests = struct
  let start_overlapping_apps_clients () : scenario =
    { name = "start_overlapping_apps_clients"; source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "shared_apps_context"; "new_without_cache"; "to_path_buf"; "personal"; "Some"; "into"; "new"; "test_mcp_config"; "default"; "channel"; "unscoped"; "clone"; "create_test_tool"; "create_test_apps_client"; "pin"; "start_server_task"; "bail"; "changed"; "spawn"; "start" ];
      steps = [] }
  let overlapping_apps_startups_share_tools_and_keep_their_own_connections () : scenario =
    { name = "overlapping_apps_startups_share_tools_and_keep_their_own_connections"; source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "start_overlapping_apps_clients"; "path"; "notify_one"; "load"; "read"; "shutdown"; "call_tool"; "into"; "Ok"; "from"; "Some"; "unwrap_or" ];
      steps = [ (Assert_eq, "first.list_requests.load(Ordering::SeqCst), 1");
        (Assert_eq, "second.list_requests.load(Ordering::SeqCst), 0");
        (Assert_eq, "client.tool_catalog.read(tool_names).await, [\"lookup\"]");
        (Assert, "!reply.is_error.unwrap_or(false)") ] }
  let waiting_for_apps_tools_uses_the_configured_startup_timeout () : scenario =
    { name = "waiting_for_apps_tools_uses_the_configured_startup_timeout"; source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "start_overlapping_apps_clients"; "path"; "from_secs"; "notify_one"; "try_join"; "matches"; "Err"; "contains"; "load"; "Ok" ];
      steps = [ (Assert, "matches!(result, Err(StartupOutcomeError::Failed { error, .. }) if error.contains(\"timed out\"))");
        (Assert_eq, "second.list_requests.load(Ordering::SeqCst), 0") ] }
  let cancelling_an_apps_startup_releases_the_waiting_client () : scenario =
    { name = "cancelling_an_apps_startup_releases_the_waiting_client"; source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "start_overlapping_apps_clients"; "path"; "notified"; "bail"; "sleep"; "abort"; "timeout"; "notify_one"; "read"; "shutdown"; "Ok" ];
      steps = [ (Assert_eq, "recovered.tool_catalog.read(tool_names).await, [\"peer_lookup\"]") ] }
end

module CodexMcpSrcRmcpClientProvenanceTests = struct
  let app_tool () : scenario =
    { name = "app_tool"; source = "codex-mcp/src/rmcp_client/provenance_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "codex_apps_tool_info_from_listed_tool"; "new"; "to_string"; "default"; "Some" ];
      steps = [] }
  let provenance_preserves_short_descriptions_and_membership () : scenario =
    { name = "provenance_preserves_short_descriptions_and_membership"; source = "codex-mcp/src/rmcp_client/provenance_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "into_iter"; "map"; "app_tool"; "clone"; "Some"; "to_string"; "into"; "add_plugin_provenance_to_tool" ];
      steps = [ (Assert_eq, "tool, expected") ] }
  let provenance_bounds_aggregate_names_and_retains_all_associations () : scenario =
    { name = "provenance_bounds_aggregate_names_and_retains_all_associations"; source = "codex-mcp/src/rmcp_client/provenance_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "repeat"; "len"; "clone"; "map"; "collect"; "app_tool"; "add_plugin_provenance_to_tool"; "as_deref"; "unwrap"; "strip_prefix"; "matches"; "count"; "starts_with"; "ends_with" ];
      steps = [ (Assert, "note.len() <= MAX_PLUGIN_PROVENANCE_BYTES");
        (Assert_eq, "note.len(), MAX_PLUGIN_PROVENANCE_BYTES");
        (Assert_eq, "note, \"This tool is part of 1 plugin.\"");
        (Assert, "shown > 0 && shown < names.len()");
        (Assert, "note.starts_with(&format!(\"This tool is part of plugins `{}`\", names[0]))");
        (Assert, "note.ends_with(&format!(\", and {} more.\", names.len() - shown))");
        (Assert_eq, "tool, expected") ] }
end

module CodexMcpSrcRmcpClientCredentialPolicyTests = struct
  let executor_credentials_reject_host_fallback_for_arbitrary_environment_names () : scenario =
    { name = "executor_credentials_reject_host_fallback_for_arbitrary_environment_names"; source = "codex-mcp/src/rmcp_client_credential_policy_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "resolve_bearer_token"; "Some"; "expect_err"; "to_string" ];
      steps = [ (Assert_eq, "error.to_string(), \"MCP server 'docs' requires executor-side environment credential resolution; update the executor to a version that supports it (host fallback is disabled)\",") ] }
  let servers_without_environment_credentials_do_not_require_host_fallback () : scenario =
    { name = "servers_without_environment_credentials_do_not_require_host_fallback"; source = "codex-mcp/src/rmcp_client_credential_policy_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "resolve_bearer_token"; "expect" ];
      steps = [ (Assert_eq, "resolve_bearer_token(\"docs\", None, policy) .expect(\"a server without an environment credential needs no resolution\"), None,");
        (Expect, "a server without an environment credential needs no resolution") ] }
  let configured_credentials_retain_host_environment_resolution () : scenario =
    { name = "configured_credentials_retain_host_environment_resolution"; source = "codex-mcp/src/rmcp_client_credential_policy_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "var"; "Ok"; "is_empty"; "Err"; "to_string"; "Some"; "NotUnicode"; "resolve_bearer_token"; "map_err" ];
      steps = [ (Assert_eq, "resolve_bearer_token( \"docs\", Some(\"PATH\"), McpCredentialPolicy::HostFallbackAllowed ) .map_err(|error| error.to_string()), expected,") ] }
end

module CodexMcpSrcRuntime = struct
  let stdio_server () : scenario =
    { name = "stdio_server"; source = "codex-mcp/src/runtime.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "default"; "to_string"; "new" ];
      steps = [] }
  let publication_gate_opens_only_for_the_winning_candidate () : scenario =
    { name = "publication_gate_opens_only_for_the_winning_candidate"; source = "codex-mcp/src/runtime.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "pending"; "spawn"; "wait"; "yield_now"; "is_finished"; "send"; "expect"; "drop" ];
      steps = [ (Assert, "!wait.is_finished()");
        (Expect, "publish candidate");
        (Assert, "wait.await.expect(\"gate task\")");
        (Expect, "gate task");
        (Assert, "!gate.wait().await") ] }
  let cached_bindings_follow_the_clients_catalog_revision () : scenario =
    { name = "cached_bindings_follow_the_clients_catalog_revision"; source = "codex-mcp/src/runtime.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "shared_apps_context"; "default"; "path"; "to_path_buf"; "personal"; "create_test_manager_with_ready_apps_client"; "list_all_tools"; "test_mcp_config"; "insert"; "unscoped"; "new"; "clone"; "Some"; "empty"; "store"; "latest_call_tool_without_attribution"; "lock"; "unwrap"; "is_none" ];
      steps = [ (Assert, "published.cached_binding.lock().unwrap().is_none()");
        (Expect, "initial binding");
        (Expect, "cached initial binding");
        (Assert, "Arc::ptr_eq(&before, &repeated)");
        (Expect, "refreshed binding");
        (Assert, "!Arc::ptr_eq(&before, &refreshed)");
        (Expect, "refreshed call");
        (Assert, "error .to_string() .contains(\"reached refreshed call preparation\")");
        (Expect, "cached refreshed binding");
        (Assert, "Arc::ptr_eq(&refreshed, &repeated)");
        (Assert, "released.upgrade().is_none(), \"the runtime cache must not pin an unused binding\"");
        (Expect, "rebound catalog");
        (Assert, "Arc::ptr_eq( &catalog.upgrade().expect(\"retained descriptions\"), &rebound.catalog )");
        (Expect, "retained descriptions");
        (Expect, "rebound call");
        (Assert_eq, "templates.resource_templates, vec![rmcp::model::ResourceTemplate::new( \"test://{id}\", \"test-template\" )]") ] }
  let cached_bindings_are_scoped_to_the_published_runtime () : scenario =
    { name = "cached_bindings_are_scoped_to_the_published_runtime"; source = "codex-mcp/src/runtime.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "empty"; "Some"; "test_mcp_config"; "temp_dir"; "default"; "binding_from_published_runtime"; "clone"; "expect"; "ptr_eq"; "into_inner" ];
      steps = [ (Expect, "first binding");
        (Expect, "repeated binding");
        (Assert, "Arc::ptr_eq(&first, &repeated)");
        (Expect, "published runtime has no other owners");
        (Expect, "republished binding");
        (Assert, "!Arc::ptr_eq(&first, &refreshed)") ] }
  let http_server () : scenario =
    { name = "http_server"; source = "codex-mcp/src/runtime.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "default"; "to_string"; "stdio_server" ];
      steps = [] }
  let local_stdio_requires_local_stdio_availability () : scenario =
    { name = "local_stdio_requires_local_stdio_availability"; source = "codex-mcp/src/runtime.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "environment_manager_without_environments"; "from"; "resolve_server_environment"; "stdio_server"; "Ok"; "Err" ];
      steps = [ (Panic, "\"local stdio MCP should require a local environment\"");
        (Assert_eq, "error, \"local stdio MCP server `stdio` requires a local environment\"") ] }
  let local_http_does_not_require_local_stdio_availability () : scenario =
    { name = "local_http_does_not_require_local_stdio_availability"; source = "codex-mcp/src/runtime.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "environment_manager_without_environments"; "from"; "resolve_server_environment"; "http_server"; "Ok"; "Err"; "is_none" ];
      steps = [ (Panic, "\"local HTTP MCP should resolve: {error}\"");
        (Assert, "resolved_runtime.is_none()") ] }
  let http_headers_helper_requires_a_host_runtime () : scenario =
    { name = "http_headers_helper_requires_a_host_runtime"; source = "codex-mcp/src/runtime.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "from_value"; "json"; "expect"; "to_string"; "environment_manager_without_environments"; "upsert_environment"; "clone"; "new"; "temp_dir"; "resolve_http_client"; "err"; "as_deref"; "Some"; "current_exe"; "create_for_tests"; "try_local_environment"; "is_none"; "default_for_tests"; "ptr_eq"; "local_http_client" ];
      steps = [ (Expect, "HTTP server with an implicit local environment");
        (Assert_eq, "hosted.resolve_http_client(\"http\", &config).err().as_deref(), Some(\"HTTP headers helper for MCP server `http` requires a local runtime\")");
        (Assert, "remote_only.try_local_environment().is_none()");
        (Expect, "a local runtime permits the helper");
        (Assert, "!Arc::ptr_eq(&client, &local.local_http_client())") ] }
  let local_http_client_is_shared_across_resolution_and_context_clones () : scenario =
    { name = "local_http_client_is_shared_across_resolution_and_context_clones"; source = "codex-mcp/src/runtime.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default_for_tests"; "environment_manager_without_environments"; "new"; "from"; "http_server"; "resolve_http_client"; "expect"; "resolve_server_environment"; "http_client_for_server"; "as_ref"; "clone"; "ptr_eq" ];
      steps = [ (Expect, "first local HTTP capability should resolve");
        (Expect, "repeated local HTTP capability should resolve");
        (Expect, "local HTTP environment should resolve");
        (Expect, "startup local HTTP capability should resolve");
        (Expect, "cloned local HTTP capability should resolve");
        (Assert, "Arc::ptr_eq(&first_client, &repeated_client)");
        (Assert, "Arc::ptr_eq(&first_client, &startup_client)");
        (Assert, "Arc::ptr_eq(&first_client, &cloned_client)") ] }
  let unknown_explicit_environment_is_rejected () : scenario =
    { name = "unknown_explicit_environment_is_rejected"; source = "codex-mcp/src/runtime.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "environment_manager_without_environments"; "from"; "resolve_server_environment"; "stdio_server"; "Ok"; "Err" ];
      steps = [ (Panic, "\"unknown MCP environment should fail\"");
        (Assert_eq, "error, \"MCP server `stdio` references unknown environment id `remote`\"") ] }
  let explicit_remote_stdio_and_http_accept_named_environment () : scenario =
    { name = "explicit_remote_stdio_and_http_accept_named_environment"; source = "codex-mcp/src/runtime.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "create_for_tests"; "Some"; "to_string"; "from"; "stdio_server"; "from_path"; "temp_dir"; "resolve_server_environment"; "http_server"; "Ok"; "Err"; "is_some"; "resolve_http_client"; "expect"; "ptr_eq"; "get_http_client" ];
      steps = [ (Panic, "\"remote MCP should resolve: {error}\"");
        (Assert, "resolved_runtime.is_some()");
        (Panic, "\"remote HTTP helper should be rejected\"");
        (Assert_eq, "error, \"HTTP headers helpers can only run in the local environment\"");
        (Expect, "remote HTTP MCP should resolve");
        (Expect, "remote HTTP MCP should have an environment");
        (Expect, "remote HTTP capability should resolve");
        (Assert, "Arc::ptr_eq( &remote_client, &remote_environment.get_http_client() )") ] }
  let remote_stdio_accepts_foreign_absolute_cwd () : scenario =
    { name = "remote_stdio_accepts_foreign_absolute_cwd"; source = "codex-mcp/src/runtime.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "create_for_tests"; "Some"; "to_string"; "from"; "stdio_server"; "parse"; "expect"; "into"; "resolve_server_environment"; "Ok"; "Err"; "is_some" ];
      steps = [ (Expect, "foreign cwd URI");
        (Panic, "\"foreign cwd should resolve: {error}\"");
        (Assert, "resolved_runtime.is_some()") ] }
  let local_stdio_accepts_local_environment_when_available () : scenario =
    { name = "local_stdio_accepts_local_environment_when_available"; source = "codex-mcp/src/runtime.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default_for_tests"; "from"; "resolve_server_environment"; "stdio_server"; "Ok"; "Err"; "is_some" ];
      steps = [ (Panic, "\"local stdio MCP should resolve: {error}\"");
        (Assert, "resolved_runtime.is_some()") ] }
end

module CodexMcpSrcRuntimeAppsToolRefreshTests = struct
  let stale_apps_refresh_does_not_publish () : scenario =
    { name = "stale_apps_refresh_does_not_publish"; source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "from_external_chatgpt_tokens"; "from_auth_for_testing_with_home"; "clone"; "path"; "to_path_buf"; "shared_apps_context"; "default"; "personal"; "new"; "create_test_manager_with_ready_apps_client"; "Some"; "list_all_tools"; "stable_catalog_revisions"; "expect"; "empty"; "store"; "test_mcp_config"; "get_token"; "capture_apps_tool_refresh" ];
      steps = [ (Expect, "Apps catalog is ready");
        (Panic, "\"refresh completed before tools/list was released\"");
        (Assert, "admit_hook().is_err(), \"pending config refresh revokes hook admission before publication\"");
        (Assert, "refresh.await?.is_none(), \"runtime invalidation supersedes the fetch\"");
        (Panic, "\"refresh completed before tools/list was released\"");
        (Assert, "admit_hook().is_err(), \"logout revokes hook admission\"");
        (Assert, "refresh.await?.is_none(), \"logout supersedes the fetch\"");
        (Assert, "!cache.has_current_tools(), \"stale tools reached the shared cache\"");
        (Assert, "connections .stable_catalog_revisions( &[], &HashSet::new()) .await .as_ref() == Some(&revision), \"a stale fetch invalidated the existing client catalog\"") ] }
end

module CodexMcpSrcRuntimeSharedConnectionTests = struct
  let forced_refresh_replaces_pending_connection_without_interrupting_other_chats () : scenario =
    { name = "forced_refresh_replaces_pending_connection_without_interrupting_other_chats"; source = "codex-mcp/src/runtime_shared_connection_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "key"; "context"; "config"; "new"; "startup"; "clone"; "connect"; "boxed"; "shared"; "poll"; "is_pending"; "pin"; "notified"; "create_ready_async_managed_client"; "Some"; "empty"; "insert_test_client"; "test_mcp_config"; "temp_dir" ];
      steps = [ (Assert, "futures::poll!(&mut poll_first).is_pending()");
        (Assert, "futures::poll!(&mut other).is_pending()");
        (Assert, "futures::poll!(&mut binding).is_pending()");
        (Expect, "forced refresh must not wait for the old startup");
        (Assert_eq, "starts.load(Ordering::SeqCst), 2");
        (Expect, "binding from the old publication");
        (Assert, "binding .list_resources(&McpServerKey::unscoped(\"test_server\"), None) .await .is_err()");
        (Assert, "transport.is_closed().await") ] }
end

let all_scenarios =
  [ CodexMcpSrcElicitationTests.abandonment_is_ordered_and_exactly_once_when_the_native_waiter_is_dropped ();
    CodexMcpSrcElicitationTests.bounded_sources_preserve_backpressure_across_close ();
    CodexMcpSrcElicitationTests.abandonment_closed_receiver_cleans_up_without_delivery_or_replay ();
    CodexMcpSrcElicitationTests.abandonment_close_joins_elected_actions_and_rejects_retained_router_admission ();
    CodexMcpSrcElicitationTests.abandonment_close_invalidates_a_published_responder_before_returning ();
    CodexMcpSrcElicitationTests.abandonment_resolve_reports_failed_response_delivery_once ();
    CodexMcpSrcElicitationTests.approved_response ();
    CodexMcpSrcElicitationTests.elicitation_fixture ();
    CodexMcpSrcElicitationTests.form_elicitations ();
    CodexMcpSrcElicitationTests.permission_elicitation_preserves_automatic_review_decisions ();
    CodexMcpSrcElicitationTests.elicitation_without_an_automatic_decision_prompts ();
    CodexMcpSrcElicitationTests.assert_declined ();
    CodexMcpSrcElicitationTests.closed_event_channel_immediately_cleans_up_pending_elicitation ();
    CodexMcpSrcElicitationTests.strict_auto_review_respects_explicit_elicitation_denials ();
    CodexMcpSrcElicitationTests.strict_auto_review_preserves_guardian_denials_and_cancellations ();
    CodexMcpSrcElicitationTests.strict_auto_review_fails_closed_without_a_canonical_decision ();
    CodexMcpSrcElicitationTests.reused_elicitation_senders_follow_each_servers_latest_permission_authority ();
    CodexMcpSrcElicitationTests.verification_fixture ();
    CodexMcpSrcElicitationTests.user_verification_requires_the_app_even_when_policy_would_approve_or_decline ();
    CodexMcpSrcElicitationTests.user_verification_cancels_when_no_app_can_receive_the_request ();
    CodexMcpSrcElicitationTests.user_verification_cancels_for_an_event_receiver_without_host_activation ();
    CodexMcpSrcElicitationTests.user_verification_drops_pending_response_when_the_request_is_cancelled ();
    CodexMcpSrcElicitationTests.user_verification_rejects_attached_servers_even_if_they_use_the_plugin_service_name ();
    CodexMcpSrcAuthChangesTests.on_custom_notification ();
    CodexMcpSrcAuthChangesTests.auth_notifications_require_opt_in_and_follow_client_lifetime ();
    CodexMcpSrcAuthElicitation.auth_failure_result ();
    CodexMcpSrcAuthElicitation.parses_auth_failure_from_trusted_connector_metadata ();
    CodexMcpSrcAuthElicitation.rejects_missing_or_mismatched_connector_ids ();
    CodexMcpSrcAuthElicitation.detects_auth_failure_without_an_install_url ();
    CodexMcpSrcAuthElicitation.auth_failure_detection_requires_trusted_connector_identity_and_auth_flag ();
    CodexMcpSrcAuthElicitation.detects_each_supported_connector_auth_reason ();
    CodexMcpSrcAuthElicitation.builds_url_elicitation_payload ();
    CodexMcpSrcAuthElicitation.builds_auth_elicitation_plan ();
    CodexMcpSrcAuthTests.deferred_connection_keeps_runtime_source_and_captured_account_policy ();
    CodexMcpSrcAuthTests.request_auth_rejects_a_new_owner_on_an_existing_session ();
    CodexMcpSrcAuthTests.request_auth_requires_a_bound_owner ();
    CodexMcpSrcMcpAuth.callback_resolution_preserves_registered_and_legacy_clients ();
    CodexMcpSrcMcpAuth.resolve_oauth_scopes_prefers_explicit ();
    CodexMcpSrcMcpAuth.resolve_oauth_scopes_prefers_configured_over_discovered ();
    CodexMcpSrcMcpAuth.resolve_oauth_scopes_uses_discovered_when_needed ();
    CodexMcpSrcMcpAuth.resolve_oauth_scopes_preserves_explicitly_empty_configured_scopes ();
    CodexMcpSrcMcpAuth.resolve_oauth_scopes_falls_back_to_empty ();
    CodexMcpSrcMcpAuth.should_retry_without_scopes_only_for_discovered_provider_errors ();
    CodexMcpSrcMcpModTests.ema_auth_statuses_do_not_wait_for_account_refresh ();
    CodexMcpSrcMcpModTests.status_snapshot_only_downgrades_oauth_and_ema_authentication_failures ();
    CodexMcpSrcMcpModTests.ema_catalog_allows_only_configured_servers_without_widening_policy ();
    CodexMcpSrcMcpModTests.qualified_mcp_tool_name_prefix_sanitizes_server_names_without_lowercasing ();
    CodexMcpSrcMcpModTests.mcp_server_permissions_handle_unattached_and_threadless_servers ();
    CodexMcpSrcMcpModTests.mcp_prompt_auto_approval_honors_unrestricted_managed_profiles ();
    CodexMcpSrcMcpModTests.mcp_prompt_auto_approval_honors_approved_tools_in_all_permission_modes ();
    CodexMcpSrcMcpModTests.tool_plugin_context_collects_app_and_mcp_sources ();
    CodexMcpSrcMcpModTests.selected_plugin_attribution_does_not_join_an_unrelated_local_summary ();
    CodexMcpSrcMcpModTests.codex_apps_mcp_url_for_base_url_uses_plugin_service_paths ();
    CodexMcpSrcMcpModTests.codex_apps_server_config_uses_plugin_service_path ();
    CodexMcpSrcMcpModTests.codex_apps_server_config_forwards_thread_originator_header ();
    CodexMcpSrcMcpModTests.codex_apps_server_config_sets_product_sku_header ();
    CodexMcpSrcMcpModTests.codex_apps_server_config_forwards_originator_and_configured_product_sku_headers ();
    CodexMcpSrcMcpModTests.effective_mcp_servers_preserve_executor_credential_policy ();
    CodexMcpSrcMcpModTests.effective_mcp_servers_preserve_chatgpt_auth_for_trusted_origins ();
    CodexMcpSrcMcpModTests.effective_mcp_servers_reject_untrusted_origins_for_chatgpt_auth ();
    CodexMcpSrcMcpModTests.effective_mcp_servers_preserve_runtime_servers ();
    CodexMcpSrcRmcpClient.discovery_tags_follow_session_default_and_transport ();
    CodexMcpSrcRmcpClient.failed_startup_timing_does_not_describe_a_recovered_connection ();
    CodexMcpSrcRmcpClient.startup_outcome_error_identifies_authentication_required ();
    CodexMcpSrcRmcpClient.missing_server_implementation_uses_configured_server_name ();
    CodexMcpSrcRmcpClient.advertised_server_implementation_takes_precedence_over_configured_name ();
    CodexMcpSrcRmcpClient.mcp_initialize_advertises_client_extensions ();
    CodexMcpSrcRmcpClient.tool_with_connector_meta ();
    CodexMcpSrcRmcpClient.custom_mcp_connector_metadata_is_stripped ();
    CodexMcpSrcRmcpClient.codex_apps_connector_metadata_is_preserved ();
    CodexMcpSrcRmcpClientAppsStartupTests.start_overlapping_apps_clients ();
    CodexMcpSrcRmcpClientAppsStartupTests.overlapping_apps_startups_share_tools_and_keep_their_own_connections ();
    CodexMcpSrcRmcpClientAppsStartupTests.waiting_for_apps_tools_uses_the_configured_startup_timeout ();
    CodexMcpSrcRmcpClientAppsStartupTests.cancelling_an_apps_startup_releases_the_waiting_client ();
    CodexMcpSrcRmcpClientProvenanceTests.app_tool ();
    CodexMcpSrcRmcpClientProvenanceTests.provenance_preserves_short_descriptions_and_membership ();
    CodexMcpSrcRmcpClientProvenanceTests.provenance_bounds_aggregate_names_and_retains_all_associations ();
    CodexMcpSrcRmcpClientCredentialPolicyTests.executor_credentials_reject_host_fallback_for_arbitrary_environment_names ();
    CodexMcpSrcRmcpClientCredentialPolicyTests.servers_without_environment_credentials_do_not_require_host_fallback ();
    CodexMcpSrcRmcpClientCredentialPolicyTests.configured_credentials_retain_host_environment_resolution ();
    CodexMcpSrcRuntime.stdio_server ();
    CodexMcpSrcRuntime.publication_gate_opens_only_for_the_winning_candidate ();
    CodexMcpSrcRuntime.cached_bindings_follow_the_clients_catalog_revision ();
    CodexMcpSrcRuntime.cached_bindings_are_scoped_to_the_published_runtime ();
    CodexMcpSrcRuntime.http_server ();
    CodexMcpSrcRuntime.local_stdio_requires_local_stdio_availability ();
    CodexMcpSrcRuntime.local_http_does_not_require_local_stdio_availability ();
    CodexMcpSrcRuntime.http_headers_helper_requires_a_host_runtime ();
    CodexMcpSrcRuntime.local_http_client_is_shared_across_resolution_and_context_clones ();
    CodexMcpSrcRuntime.unknown_explicit_environment_is_rejected ();
    CodexMcpSrcRuntime.explicit_remote_stdio_and_http_accept_named_environment ();
    CodexMcpSrcRuntime.remote_stdio_accepts_foreign_absolute_cwd ();
    CodexMcpSrcRuntime.local_stdio_accepts_local_environment_when_available ();
    CodexMcpSrcRuntimeAppsToolRefreshTests.stale_apps_refresh_does_not_publish ();
    CodexMcpSrcRuntimeSharedConnectionTests.forced_refresh_replaces_pending_connection_without_interrupting_other_chats () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
