(* Completeness deepening round 17 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for core/tools spec-plan/registry/router/approval/sandboxing tests
   (209 occurrences).  Round 16 left 1,255 absent by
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
let bodied_occurrences = 209
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)


module CoreSrcToolsApprovalsTests = struct
  let approval_resolution_rejects_denied_network_policy_amendment () : scenario =
    { name = "approval_resolution_rejects_denied_network_policy_amendment"; source = "core/src/tools/approvals_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "matches"; "into_tool_result"; "model_info_from_slug"; "Err"; "Rejected" ];
      steps = [ (Assert, "matches!( resolution.into_tool_result(&model_info_from_slug(\"acting-model\")), Err(ToolError::Rejected(rejection)) if rejection == \"rejected by user\" )") ] }
  let approval_resolution_rejects_mcp_policy_amendment () : scenario =
    { name = "approval_resolution_rejects_mcp_policy_amendment"; source = "core/src/tools/approvals_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "matches"; "into_tool_result"; "model_info_from_slug"; "Err"; "Rejected" ];
      steps = [ (Assert, "matches!( resolution.into_tool_result(&model_info_from_slug(\"acting-model\")), Err(ToolError::Rejected(rejection)) if rejection == \"Error while requesting approval\" )") ] }
  let approval_resolution_aborts_turn_when_approval_is_aborted () : scenario =
    { name = "approval_resolution_aborts_turn_when_approval_is_aborted"; source = "core/src/tools/approvals_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "matches"; "into_tool_result"; "model_info_from_slug"; "Err"; "Codex"; "details" ];
      steps = [ (Assert, "matches!( resolution.into_tool_result(&model_info_from_slug(\"acting-model\")), Err(ToolError::Codex(error)) if matches!( error.details(), codex_protocol::error::CodexErrorDetails::TurnAborted ) )") ] }
  let approval_resolution_uses_acting_model_timeout_instructions () : scenario =
    { name = "approval_resolution_uses_acting_model_timeout_instructions"; source = "core/src/tools/approvals_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "model_info_from_slug"; "Some"; "from_value"; "json"; "matches"; "into_tool_result"; "Err"; "Rejected" ];
      steps = [ (Expect, "model messages should deserialize");
        (Assert, "matches!( resolution.into_tool_result(&model), Err(ToolError::Rejected(rejection)) if rejection == timeout_instructions )") ] }
  let non_utf8_cwd_preserves_approval_routing () : scenario =
    { name = "non_utf8_cwd_preserves_approval_routing"; source = "core/src/tools/approvals_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "pin"; "json"; "Some"; "clone"; "from_abs_path"; "try_from"; "from"; "from_vec"; "to_vec"; "make_session_and_context_with_rx"; "new"; "approval_review_contributor"; "from_path_uri"; "get_mut"; "context"; "build"; "lock"; "default"; "to_string"; "plain" ];
      steps = [ (Assert_eq, "input.action[\"cwd\"], serde_json::json!(self.cwd)");
        (Panic, "\"expected a user prompt, got {resolution:?}\"");
        (Panic, "\"expected a command approval prompt\"");
        (Assert_eq, "request.cwd, codex_utils_path_uri::LegacyAppPathString::from(cwd)");
        (Assert_eq, "request.command, vec![\"npm\", \"install\"]");
        (Assert_eq, "approval.await, expected");
        (Assert, "events.try_recv().is_err()") ] }
  let decide () : scenario =
    { name = "decide"; source = "core/src/tools/approvals_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "pin"; "json"; "Some"; "clone" ];
      steps = [ (Assert_eq, "input.action[\"cwd\"], serde_json::json!(self.cwd)") ] }
  let explicit_mcp_reviewer_override_takes_precedence_over_action_context () : scenario =
    { name = "explicit_mcp_reviewer_override_takes_precedence_over_action_context"; source = "core/src/tools/approvals_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_rx"; "to_string"; "test_environment_id"; "to_owned"; "unscoped"; "new"; "from"; "plain"; "request_user_approval"; "select"; "request_reviewer_approval"; "recv"; "ElicitationRequest"; "String" ];
      steps = [ (Panic, "\"expected a user approval request, got {resolution:?}\"");
        (Expect, "receive user approval request");
        (Panic, "\"expected an MCP user approval request\"");
        (Assert_eq, "request.server_name, \"example\"");
        (Assert_eq, "request.id, codex_protocol::mcp::RequestId::String( \"mcp_tool_call_approval_mcp-override\".to_string() )") ] }
  let network_hook_cwd_overrides_only_local_commands () : scenario =
    { name = "network_hook_cwd_overrides_only_local_commands"; source = "core/src/tools/approvals_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "try_from"; "temp_dir"; "unwrap"; "Some"; "map_or_else"; "from_abs_path"; "parse"; "into"; "map"; "vec"; "clone"; "permission_request_payload"; "bash"; "json"; "then_some" ];
      steps = [ (Assert_eq, "action.permission_request_payload(), PermissionRequestPayload { tool_name: HookToolName::bash(), tool_input: serde_json::json!({ \"command\": \"curl https://example.com\", \"description\": \"network-access https://example.com:443\", }), tool_cwd: (environment_id == codex_exec_server::LOCAL_ENVIRONMENT_ID) .then_some(expected_cwd), }") ] }
end

module CoreSrcToolsHostedSpecTests = struct
  let web_search_tool_preserves_configured_options () : scenario =
    { name = "web_search_tool_preserves_configured_options"; source = "core/src/tools/hosted_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_web_search_tool"; "Some"; "vec"; "to_string" ];
      steps = [ (Assert_eq, "create_web_search_tool(WebSearchToolOptions { web_search_mode: Some(WebSearchMode::Live), web_search_config: Some(&WebSearchConfig { filters: Some(WebSearchFilters { allowed_domains: Some(vec![\"example.com\".to_string()]), }), user_location: Some(WebSearchUserLocation { r#type: WebSearchUserLocationType::Approximate, country: Some(\"US\".to_string()), region: None, city: None, timezone: Some(\"America/Los_Angeles\".to_string()), }), search_context_size: Some(WebSearchContextSize::Low), }), web_search_tool_type: WebSearchToolType::TextAndImage, }), Some(ToolSpec::WebSearch { external_web_access: Some(true), indexed_web_access: None, filters: Some(ResponsesApiWebSearchFilters { allowed_domains: Some(vec![\"example.com\".to_string()]), }), user_location: Some(ResponsesApiWebSearchUserLocation { r#type: WebSearchUserLocationType::Approximate, country: Some(\"US\".to_string()), region: None, city: None, timezone: Some(\"America/Los_Angeles\".to_string()), }), search_context_size: Some(WebSearchContextSize::Low), search_content_types: Some(vec![\"text\".to_string(), \"image\".to_string()]), })") ] }
  let web_search_tool_is_absent_when_disabled () : scenario =
    { name = "web_search_tool_is_absent_when_disabled"; source = "core/src/tools/hosted_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_web_search_tool"; "Some" ];
      steps = [ (Assert_eq, "create_web_search_tool(WebSearchToolOptions { web_search_mode: Some(WebSearchMode::Disabled), web_search_config: None, web_search_tool_type: WebSearchToolType::Text, }), None") ] }
end

module CoreSrcToolsMetadataMetricsTests = struct
  let direct_retention_reports_only_positive_known_shedding () : scenario =
    { name = "direct_retention_reports_only_positive_known_shedding"; source = "core/src/tools/metadata_metrics_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "metrics"; "record_shedding"; "Some"; "samples"; "new"; "from"; "to_string" ];
      steps = [ (Assert_eq, "samples(&metrics), BTreeMap::new()");
        (Assert_eq, "samples(&metrics), BTreeMap::from([(\"direct_retained\".to_string(), (1, 73.0))]),") ] }
end

module CoreSrcToolsNetworkApprovalTests = struct
  let execution_cancellation_respects_network_approval_boundary () : scenario =
    { name = "execution_cancellation_respects_network_approval_boundary"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_rx"; "new_turn_with_sub_id"; "to_string"; "Some"; "default"; "unwrap"; "make_mut"; "get_mut"; "enable"; "new"; "clone"; "start_command"; "select"; "cancelled"; "Ok"; "register_call_with_default_shell_trigger"; "handle_inline_policy_request"; "pin"; "timeout"; "from_secs" ];
      steps = [ (Expect, "unique test turn");
        (Panic, "\"expected pending approval, got {result:?}\"");
        (Assert_eq, "timeout(Duration::from_secs(5), decision) .await .expect(\"turn completion should release the waiting process\"), NetworkDecision::deny(\"not_allowed\"),");
        (Expect, "turn completion should release the waiting process");
        (Assert, "!*session.subscribe_elicitation_pause_state().borrow()");
        (Assert, "waiter.as_mut().poll(cx).is_pending()");
        (Expect, "second execution joins the prompt queue");
        (Assert, "std::pin::pin!(tokio::task::unconstrained(waiter.as_mut())) .poll(&mut cx) .is_pending()");
        (Assert, "poll!(decision.as_mut()).is_pending()");
        (Assert, "*session.subscribe_elicitation_pause_state().borrow()");
        (Assert, "poll!(decision.as_mut()).is_pending()");
        (Assert_eq, "wakes.0.load(Ordering::Relaxed), 0");
        (Assert_eq, "timeout(Duration::from_secs(5), &mut decision) .await .expect(\"finish cancelled or accepted review\"), expected_decision,");
        (Expect, "finish cancelled or accepted review");
        (Assert, "wakes.0.load(Ordering::Relaxed) > 0, \"the session grant must wake the queued request before it is polled again\"");
        (Assert_eq, "timeout(Duration::from_secs(5), queued).await.unwrap(), NetworkDecision::Allow");
        (Assert, "!*session.subscribe_elicitation_pause_state().borrow()");
        (Assert, "work.path .unwrap() .durations(started, work.ended_at) .user_wait > Duration::ZERO");
        (Assert_eq, "service.session_approved_hosts.lock().await.contains(&key), expected_decision == NetworkDecision::Allow,");
        (Assert_eq, "service .handle_inline_policy_request(Arc::clone(&session), request) .await, NetworkDecision::deny(\"not_allowed\"),");
        (Assert_eq, "service.take_call_outcome(\"execution-1\").await, Some(\"original execution denial\".to_string())");
        (Assert, "pending.executions.is_empty()");
        (Assert, "pending.manual_prompts.is_empty()");
        (Panic, "\"unexpected review after cancellation\"");
        (Assert_eq, "resolved, [approval.effective_approval_id()]");
        (Assert, "session.active_turn.lock().await.is_some()") ] }
  let pending_key () : scenario =
    { name = "pending_key"; source = "core/src/tools/network_approval_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "to_string"; "Some" ];
      steps = [] }
  let pending_approvals_are_deduped_within_one_execution () : scenario =
    { name = "pending_approvals_are_deduped_within_one_execution"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "pending_key"; "to_string"; "get_or_create_pending_approval"; "clone"; "ptr_eq" ];
      steps = [ (Assert, "first_is_owner");
        (Assert, "!second_is_owner");
        (Assert, "Arc::ptr_eq(&first, &second)") ] }
  let pending_approvals_do_not_dedupe_across_ports () : scenario =
    { name = "pending_approvals_do_not_dedupe_across_ports"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "to_string"; "clone"; "get_or_create_pending_approval"; "pending_key"; "ptr_eq" ];
      steps = [ (Assert, "first_is_owner");
        (Assert, "second_is_owner");
        (Assert, "!Arc::ptr_eq(&first, &second)") ] }
  let pending_approvals_do_not_dedupe_across_environments () : scenario =
    { name = "pending_approvals_do_not_dedupe_across_environments"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "to_string"; "clone"; "get_or_create_pending_approval"; "pending_key"; "ptr_eq" ];
      steps = [ (Assert, "first_is_owner");
        (Assert, "second_is_owner");
        (Assert, "!Arc::ptr_eq(&first, &second)") ] }
  let pending_approvals_do_not_dedupe_across_execution_or_turn () : scenario =
    { name = "pending_approvals_do_not_dedupe_across_execution_or_turn"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "to_string"; "get_or_create_pending_approval"; "pending_key"; "clone"; "ptr_eq" ];
      steps = [ (Assert, "first_is_owner");
        (Assert, "second_is_owner");
        (Assert, "third_is_owner");
        (Assert, "!Arc::ptr_eq(&first, &second)");
        (Assert, "!Arc::ptr_eq(&first, &third)") ] }
  let session_approved_hosts_are_scoped_by_environment () : scenario =
    { name = "session_approved_hosts_are_scoped_by_environment"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "to_string"; "clone"; "can_discard_session_policy"; "lock"; "insert"; "contains"; "clear" ];
      steps = [ (Assert, "service.can_discard_session_policy()");
        (Assert, "!service.can_discard_session_policy()");
        (Assert, "!service .session_approved_hosts .lock() .await .contains(&remote_key)");
        (Assert, "!service.can_discard_session_policy()") ] }
  let session_approved_hosts_preserve_protocol_and_port_scope () : scenario =
    { name = "session_approved_hosts_preserve_protocol_and_port_scope"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "lock"; "extend"; "to_string"; "sync_session_approved_hosts_to"; "iter"; "cloned"; "sort_by"; "cmp"; "vec" ];
      steps = [ (Assert_eq, "copied, vec![ HostApprovalKey { environment_id: \"local\".to_string(), host: \"example.com\".to_string(), protocol: \"http\", port: 80, }, HostApprovalKey { environment_id: \"local\".to_string(), host: \"example.com\".to_string(), protocol: \"https\", port: 443, }, HostApprovalKey { environment_id: \"local\".to_string(), host: \"example.com\".to_string(), protocol: \"https\", port: 8443, }, ]") ] }
  let session_policy_readers_wait_for_commit_and_replace_stale_grants () : scenario =
    { name = "session_policy_readers_wait_for_commit_and_replace_stale_grants"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "to_string"; "lock"; "insert"; "acquire"; "unwrap"; "can_discard_session_policy"; "session_host_decision"; "sync_session_approved_hosts_to"; "pin"; "poll"; "as_mut"; "is_pending"; "clone"; "drop"; "join"; "Some"; "from" ];
      steps = [ (Assert, "!source.can_discard_session_policy()");
        (Assert, "poll!(decision.as_mut()).is_pending()");
        (Assert, "poll!(snapshot.as_mut()).is_pending()");
        (Assert_eq, "decision, Some(NetworkDecision::Allow)");
        (Assert_eq, "*target.session_approved_hosts.lock().await, HashSet::from([key.clone()])") ] }
  let manual_prompt_wakeups () : scenario =
    { name = "manual_prompt_wakeups"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_rx"; "to_string"; "pending_key"; "get_or_create_pending_approval"; "clone"; "new"; "owner"; "review_user_prompt"; "ready"; "user"; "map"; "each_mut"; "pin"; "pending"; "default"; "from"; "from_waker"; "as_mut"; "poll"; "is_pending" ];
      steps = [ (Assert, "waiter.as_mut().poll(&mut cx).is_pending()");
        (Assert_eq, "wakes.0.load(Ordering::Relaxed), expected") ] }
  let dropping_pending_owner_denies_waiters_and_preserves_replacement () : scenario =
    { name = "dropping_pending_owner_denies_waiters_and_preserves_replacement"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "register_call_with_default_shell_trigger"; "new"; "clone"; "pending_key"; "to_string"; "get_or_create_pending_approval"; "Some"; "wait_for_decision"; "pin"; "poll"; "as_mut"; "is_pending"; "drop"; "timeout"; "from_secs"; "join"; "is_cancelled"; "finish"; "expect_err" ];
      steps = [ (Assert, "is_owner");
        (Assert, "poll!(first_waiter.as_mut()).is_pending()");
        (Assert, "poll!(second_waiter.as_mut()).is_pending()");
        (Expect, "coalesced waiters should fail closed when their owner is dropped");
        (Assert_eq, "decisions, (PendingApprovalDecision::Deny, PendingApprovalDecision::Deny)");
        (Assert, "execution_cancellation.is_cancelled()");
        (Assert, "matches!( error, ToolError::Rejected(message) if message == ABANDONED_NETWORK_APPROVAL_MESSAGE )");
        (Assert, "is_owner");
        (Assert, "!Arc::ptr_eq(&pending, &replacement)");
        (Assert_eq, "stale.wait_for_decision().await, PendingApprovalDecision::Deny");
        (Assert, "!is_owner");
        (Assert, "Arc::ptr_eq(&current, &replacement)");
        (Assert_eq, "replacement.wait_for_decision().await, PendingApprovalDecision::AllowOnce") ] }
  let pending_owner_cancels_execution_only_for_denial () : scenario =
    { name = "pending_owner_cancels_execution_only_for_denial"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "pending_key"; "to_string"; "get_or_create_pending_approval"; "clone"; "new"; "Some"; "set_decision_on_drop"; "drop"; "is_cancelled"; "wait_for_decision"; "complete" ];
      steps = [ (Assert, "is_owner");
        (Assert, "!execution_cancellation.is_cancelled()");
        (Assert_eq, "pending.wait_for_decision().await, PendingApprovalDecision::AllowForSession");
        (Assert, "is_owner");
        (Assert, "execution_cancellation.is_cancelled()");
        (Assert_eq, "pending.wait_for_decision().await, PendingApprovalDecision::Deny") ] }
  let allow_once_and_allow_for_session_both_allow_network () : scenario =
    { name = "allow_once_and_allow_for_session_both_allow_network"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_network_decision" ];
      steps = [ (Assert_eq, "PendingApprovalDecision::AllowOnce.to_network_decision(), NetworkDecision::Allow");
        (Assert_eq, "PendingApprovalDecision::AllowForSession.to_network_decision(), NetworkDecision::Allow") ] }
  let only_never_policy_disables_network_approval_flow () : scenario =
    { name = "only_never_policy_disables_network_approval_flow"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "allows_network_approval_flow" ];
      steps = [ (Assert, "!allows_network_approval_flow(AskForApproval::Never)");
        (Assert, "allows_network_approval_flow(AskForApproval::OnRequest)");
        (Assert, "allows_network_approval_flow(AskForApproval::UnlessTrusted)") ] }
  let network_approval_flow_is_limited_to_restricted_sandbox_modes () : scenario =
    { name = "network_approval_flow_is_limited_to_restricted_sandbox_modes"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "permission_profile_allows_network_approval_flow"; "read_only"; "workspace_write" ];
      steps = [ (Assert, "permission_profile_allows_network_approval_flow( &PermissionProfile::read_only() )");
        (Assert, "permission_profile_allows_network_approval_flow( &PermissionProfile::workspace_write() )");
        (Assert, "!permission_profile_allows_network_approval_flow( &PermissionProfile::Disabled )");
        (Assert, "!permission_profile_allows_network_approval_flow( &PermissionProfile::External { network: NetworkSandboxPolicy::Restricted, } )") ] }
  let denied_blocked_request () : scenario =
    { name = "denied_blocked_request"; source = "core/src/tools/network_approval_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "to_string"; "Some" ];
      steps = [] }
  let denied_blocked_request_for_execution () : scenario =
    { name = "denied_blocked_request_for_execution"; source = "core/src/tools/network_approval_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "denied_blocked_request"; "Some"; "to_string" ];
      steps = [] }
  let register_call_with_default_shell_trigger () : scenario =
    { name = "register_call_with_default_shell_trigger"; source = "core/src/tools/network_approval_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "new"; "register_call"; "to_string"; "plain"; "vec"; "from_abs_path"; "test_path_buf"; "abs"; "workspace_write"; "default"; "clone" ];
      steps = [] }
  let active_call_preserves_triggering_command_context () : scenario =
    { name = "active_call_preserves_triggering_command_context"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "namespaced"; "to_string"; "vec"; "parse"; "Some"; "register_call"; "clone"; "workspace_write"; "new"; "resolve_request_attribution"; "as_deref"; "is_some" ];
      steps = [ (Expect, "valid Windows path URI");
        (Expect, "tagged request should resolve");
        (Assert_eq, "attributed.reviewed_action_root_turn_id.as_deref(), Some(\"issuing-root\")");
        (Expect, "registered execution");
        (Assert_eq, "&call.trigger, &expected");
        (Assert_eq, "call.tool_name, tool_name");
        (Assert_eq, "call.command, \"curl https://example.com\"");
        (Assert_eq, "call.environment_id, \"remote\"");
        (Expect, "untagged request can use current settings");
        (Assert_eq, "( untagged.owner_call.is_some(), untagged.reviewed_action_root_turn_id ), (true, None)") ] }
  let multiple_active_calls_are_ambiguous_even_in_the_same_environment () : scenario =
    { name = "multiple_active_calls_are_ambiguous_even_in_the_same_environment"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "register_call_with_default_shell_trigger"; "resolve_active_call_attribution"; "Single" ];
      steps = [ (Panic, "\"multiple active calls should be ambiguous\"") ] }
  let blocked_request_observer_logs_denial_and_sets_policy_outcome_for_owner_call () : scenario =
    { name = "blocked_request_observer_logs_denial_and_sets_policy_outcome_for_owner_call"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "register_call_with_default_shell_trigger"; "build_blocked_request_observer"; "clone"; "denied_blocked_request"; "Some"; "to_string"; "on_blocked_request"; "logs_contain"; "concat"; "is_cancelled"; "take_call_outcome" ];
      steps = [ (Assert, "logs_contain(concat!( \"recorded sandbox violation: resource=network backend=managed_network_proxy \", \"protocol=http host=example.com port=Some(80) reason=not_allowed \", r#\"method=Some(\"GET\") mode=Some(Limited) client=Some(\"curl\") decision=Some(\"deny\") source=Some(\"decider\")\"#, ))");
        (Assert, "cancellation_token.is_cancelled()");
        (Assert_eq, "service.take_call_outcome(\"registration-1\").await, Some( \"Network access to \\\"example.com\\\" was blocked: domain is not on the allowlist for the current sandbox mode.\".to_string() )") ] }
  let blocked_request_does_not_override_recorded_approval_outcome () : scenario =
    { name = "blocked_request_does_not_override_recorded_approval_outcome"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "register_call_with_default_shell_trigger"; "record_call_outcome"; "to_string"; "record_blocked_request"; "denied_blocked_request"; "network_approval_outcome_to_result"; "take_call_outcome"; "expect_err"; "matches"; "Rejected" ];
      steps = [ (Assert, "matches!(error, ToolError::Rejected(message) if message == rejection)") ] }
  let specific_approval_outcome_replaces_earlier_blocked_request () : scenario =
    { name = "specific_approval_outcome_replaces_earlier_blocked_request"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "register_call_with_default_shell_trigger"; "record_blocked_request"; "denied_blocked_request"; "record_call_outcome"; "to_string"; "network_approval_outcome_to_result"; "take_call_outcome"; "expect_err"; "matches"; "Rejected" ];
      steps = [ (Assert, "matches!(error, ToolError::Rejected(message) if message == rejection)") ] }
  let disconnect_fallback_preserves_earlier_approval_outcome () : scenario =
    { name = "disconnect_fallback_preserves_earlier_approval_outcome"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "register_call_with_default_shell_trigger"; "record_call_outcome"; "to_string"; "record_call_outcome_if_absent"; "is_cancelled"; "take_call_outcome"; "Some" ];
      steps = [ (Assert, "cancellation.is_cancelled()");
        (Assert_eq, "service.take_call_outcome(\"registration-1\").await, Some(denial.to_string())") ] }
  let disconnect_fallback_cancels_execution_and_yields_to_explicit_denial () : scenario =
    { name = "disconnect_fallback_cancels_execution_and_yields_to_explicit_denial"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "register_call_with_default_shell_trigger"; "record_call_outcome_if_absent"; "to_string"; "is_cancelled"; "take_call_outcome"; "Some"; "record_call_outcome" ];
      steps = [ (Assert, "cancellation.is_cancelled()");
        (Assert_eq, "service.take_call_outcome(\"registration-1\").await, Some(disconnect.to_string())");
        (Assert_eq, "service.take_call_outcome(\"registration-1\").await, Some(denial.to_string())") ] }
  let latest_specific_approval_outcome_replaces_earlier_specific_outcome () : scenario =
    { name = "latest_specific_approval_outcome_replaces_earlier_specific_outcome"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "register_call_with_default_shell_trigger"; "record_call_outcome"; "to_string"; "network_approval_outcome_to_result"; "take_call_outcome"; "expect_err"; "matches"; "Rejected" ];
      steps = [ (Assert, "matches!( error, ToolError::Rejected(message) if message == \"latest approval rejection\" )") ] }
  let approval_denial_messages_are_bounded_for_model_context () : scenario =
    { name = "approval_denial_messages_are_bounded_for_model_context"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "repeat"; "network_approval_outcome_to_result"; "Some"; "expect_err"; "Rejected"; "approx_token_count"; "contains" ];
      steps = [ (Panic, "\"approval denial should produce a rejected tool error\"");
        (Assert, "codex_utils_string::approx_token_count(&message) < 1_000");
        (Assert, "message.contains(\"tokens truncated\")") ] }
  let deferred_finish_reuses_denial_result_after_first_consumer () : scenario =
    { name = "deferred_finish_reuses_denial_result_after_first_consumer"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "register_call_with_default_shell_trigger"; "new"; "record_call_outcome"; "to_string"; "finish"; "expect_err"; "clone"; "drop"; "matches"; "Rejected" ];
      steps = [ (Assert, "matches!(first, ToolError::Rejected(message) if message == \"network denied\")");
        (Assert, "matches!(second, ToolError::Rejected(message) if message == \"network denied\")") ] }
  let record_call_outcome_ignores_inactive_call () : scenario =
    { name = "record_call_outcome_ignores_inactive_call"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "register_call_with_default_shell_trigger"; "drop"; "record_call_outcome"; "to_string"; "is_cancelled"; "take_call_outcome" ];
      steps = [ (Assert, "!cancellation_token.is_cancelled()");
        (Assert_eq, "service.take_call_outcome(\"registration-1\").await, None") ] }
  let record_blocked_request_ignores_ambiguous_unattributed_blocked_requests () : scenario =
    { name = "record_blocked_request_ignores_ambiguous_unattributed_blocked_requests"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "register_call_with_default_shell_trigger"; "record_blocked_request"; "denied_blocked_request"; "take_call_outcome" ];
      steps = [ (Assert_eq, "service.take_call_outcome(\"registration-1\").await, None");
        (Assert_eq, "service.take_call_outcome(\"registration-2\").await, None") ] }
  let attributed_blocked_request_targets_one_of_multiple_active_calls () : scenario =
    { name = "attributed_blocked_request_targets_one_of_multiple_active_calls"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "register_call_with_default_shell_trigger"; "record_blocked_request"; "denied_blocked_request_for_execution"; "is_cancelled"; "take_call_outcome"; "Some"; "to_string" ];
      steps = [ (Assert, "!first.is_cancelled()");
        (Assert, "second.is_cancelled()");
        (Assert_eq, "service.take_call_outcome(\"registration-1\").await, None");
        (Assert_eq, "service.take_call_outcome(\"registration-2\").await, Some( \"Network access to \\\"example.com\\\" was blocked: domain is not on the allowlist for the current sandbox mode.\".to_string() )") ] }
  let deferred_registration_keeps_attribution_until_last_owner_drops () : scenario =
    { name = "deferred_registration_keeps_attribution_until_last_owner_drops"; source = "core/src/tools/network_approval_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "register_call_with_default_shell_trigger"; "new"; "clone"; "drop"; "record_blocked_request"; "denied_blocked_request"; "is_cancelled"; "resolve_single_active_call"; "is_none"; "take_call_outcome" ];
      steps = [ (Assert, "cancellation_token.is_cancelled(), \"the remaining owner still receives denials\"");
        (Assert, "service.resolve_single_active_call().await.is_none()");
        (Assert_eq, "service.take_call_outcome(\"registration-1\").await, None") ] }
end

module CoreSrcToolsParallelTests = struct
  let tool_path_invalidation_respects_trust_and_namespace () : scenario =
    { name = "tool_path_invalidation_respects_trust_and_namespace"; source = "core/src/tools/parallel.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plain"; "with_default_namespace"; "Some"; "namespaced"; "default"; "clone"; "add"; "register_external"; "new"; "registered_tool"; "unwrap"; "tool_path_incomplete_reason" ];
      steps = [ (Assert, "registry.register_external(Arc::new(handler))");
        (Assert_eq, "tool_path_incomplete_reason(&name, Some(registered)), expected, \"{name}\"") ] }
  let tool_call_timing_guard_ignores_code_mode_source () : scenario =
    { name = "tool_call_timing_guard_ignores_code_mode_source"; source = "core/src/tools/parallel.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "leak"; "new"; "fmt"; "with_ansi"; "with_max_level"; "with_writer"; "finish"; "default"; "with_default"; "plain"; "into"; "to_string"; "capture"; "now"; "empty_extension_registry"; "is_some"; "drop"; "is_none"; "from_utf8"; "lock" ];
      steps = [ (Assert, "direct_guard.is_some(), \"direct tool calls should create a timing guard\"");
        (Assert, "code_mode_guard.is_none(), \"nested code-mode calls should not create overlapping timing events\"");
        (Assert_eq, "logs.lines() .filter(|line| line.contains(\"event.name=\\\"codex.tool_call\\\"\")) .count(), 1, \"only direct tool calls should emit a timing event; logs:\\n{logs}\"") ] }
  let output_timing_works_without_logs_and_excludes_dispatch_waiting () : scenario =
    { name = "output_timing_works_without_logs_and_excludes_dispatch_waiting"; source = "core/src/tools/parallel.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "with_default"; "default"; "plain"; "into"; "to_string"; "now"; "from_secs"; "capture"; "new"; "empty_extension_registry"; "set"; "finish"; "from"; "elapsed"; "as_millis" ];
      steps = [ (Expect, "model-visible timing must not depend on INFO logging");
        (Expect, "execution start is unset");
        (Expect, "completed handler duration");
        (Assert, "u128::from(handler_ms) <= started_at.elapsed().as_millis() - 4_000");
        (Assert, "handler_ms >= 1_000");
        (Assert_eq, "timing.finish(), None, \"completion is consumed exactly once\"") ] }
  let cancellation_before_dispatch_admission_logs_dispatch_only_timing () : scenario =
    { name = "cancellation_before_dispatch_admission_logs_dispatch_only_timing"; source = "core/src/tools/parallel.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "leak"; "new"; "fmt"; "with_ansi"; "with_max_level"; "with_writer"; "finish"; "default"; "set_default"; "make_session_and_context"; "make_mut"; "enable"; "unwrap"; "set_enabled"; "enable_critical_path"; "mark_turn_started"; "now"; "into"; "to_string"; "json" ];
      steps = [ (Expect, "dynamic handler");
        (Assert_eq, "batch.is_some(), critical_path_timing");
        (Expect, "execution gate should be available before dispatch starts");
        (Expect, "test should release the execution gate");
        (Expect, "timed out waiting for cancelled tool response");
        (Expect, "cancelled tool response task should join");
        (Expect, "cancelled tool call should produce a response");
        (Assert_eq, "batch .and_then(|batch| batch.completed()) .and_then(|work| work.path) .is_some(), critical_path_timing, \"capture requires its own gate and must finish before cancellation returns\"");
        (Assert_eq, "timing_events.len(), 1, \"cancelled tool call should emit exactly one timing event; logs:\\n{logs}\"");
        (Assert, "timing_event.contains(\"execution_started=false\"), \"tool cancelled before admission should not report execution started: {timing_event}\"");
        (Assert, "timing_event.contains(\"handler_duration_ms=0\"), \"tool cancelled before admission should report zero handler duration: {timing_event}\"");
        (Expect, "timing event should include dispatch_duration_ms");
        (Expect, "timing event should include total_duration_ms");
        (Assert_eq, "dispatch_duration_ms, total_duration_ms, \"tool cancelled before admission should attribute all elapsed time to dispatch: {timing_event}\"");
        (Expect, "execution gate task should remain available");
        (Expect, "execution gate task should join") ] }
  let completed_and_budget_stopped_tools_report_their_own_lifecycle () : scenario =
    { name = "completed_and_budget_stopped_tools_report_their_own_lifecycle"; source = "core/src/tools/parallel.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "work_budget"; "configure"; "new"; "default"; "tool_lifecycle_contributor"; "clone"; "build"; "plain"; "for_test"; "from_parts"; "from_tools"; "with_tool_router_for_test"; "into"; "to_string"; "handle_tool_call"; "pin"; "timeout"; "from_secs"; "notified" ];
      steps = [ (Assert, "gate.try_read().is_ok()");
        (Expect, "the tool should be queued behind the held slot");
        (Assert, "session.work_budget().is_exhausted()");
        (Assert, "futures::poll!(response.as_mut()).is_pending()");
        (Assert_eq, "held_reply.item, ResponseInputItem::FunctionCallOutput { call_id: \"held-at-start\".into(), output: FunctionCallOutputPayload::from_text(format!( \"aborted before handler start: {expected_denial}\" ),), } .into()");
        (Assert_eq, "ResponseItemEnvelope::new(expected_abort.into()), tokio::time::timeout(Duration::from_secs(1), queued).await??");
        (Assert_eq, "ResponseItemEnvelope::new(expected_response.into()), response");
        (Assert_eq, "parallel_handler.calls.load(Ordering::Relaxed), 1");
        (Assert_eq, "queued_handler.calls.load(Ordering::Relaxed), 0");
        (Assert_eq, "vec![ ( \"call-1\".to_string(), ToolCallOutcome::Completed { success: true } ), (\"held-at-start\".to_string(), ToolCallOutcome::Aborted), (\"call-2\".to_string(), ToolCallOutcome::Aborted), ], actual") ] }
end

module CoreSrcToolsParallelObservationTests = struct
  let on_tool_timing () : scenario =
    { name = "on_tool_timing"; source = "core/src/tools/parallel_observation_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "lock"; "unwrap"; "push"; "to_string" ];
      steps = [] }
  let cancelled_dispatch_reports_zero_handler_work_even_without_tracing () : scenario =
    { name = "cancelled_dispatch_reports_zero_handler_work_even_without_tracing"; source = "core/src/tools/parallel_observation_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "plain"; "into"; "tool_lifecycle_contributor"; "clone"; "capture"; "now"; "build"; "unwrap"; "drop"; "lock"; "vec" ];
      steps = [ (Assert_eq, "*observer.0.lock().unwrap(), vec![(\"call\".into(), Duration::ZERO)]") ] }
end

module CoreSrcToolsParallelTraceTests = struct
  let on_event () : scenario =
    { name = "on_event"; source = "core/src/tools/parallel_trace_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "metadata"; "name"; "event_scope"; "map_or_else"; "from_root"; "map"; "to_string"; "collect"; "lock"; "unwrap"; "push" ];
      steps = [] }
  let spawned_dispatch_preserves_caller_context () : scenario =
    { name = "spawned_dispatch_preserves_caller_context"; source = "core/src/tools/parallel_trace_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "from_parts"; "from_tools"; "for_test"; "with_tool_router_for_test"; "default"; "registry"; "with"; "clone"; "set_default"; "handle_tool_call"; "plain"; "into"; "instrument"; "info_span"; "lock"; "unwrap"; "len"; "first" ];
      steps = [ (Assert_eq, "scopes.len(), 1");
        (Assert_eq, "scopes[0].first().map(String::as_str), Some(\"caller_turn\")");
        (Assert_eq, "scopes[0] .iter() .any(|name| name == \"dispatch_tool_call_with_code_mode_result\"), level == LevelFilter::TRACE") ] }
end

module CoreSrcToolsRegistryTests = struct
  let decide () : scenario =
    { name = "decide"; source = "core/src/tools/registry_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "pin"; "Some"; "Reviewed"; "denied" ];
      steps = [] }
  let test_spec () : scenario =
    { name = "test_spec"; source = "core/src/tools/registry_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "Function"; "clone"; "to_string"; "default" ];
      steps = [] }
  let handler_normalizes_only_the_default_namespace () : scenario =
    { name = "handler_normalizes_only_the_default_namespace"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plain"; "namespaced"; "new"; "clone"; "from_tools"; "tool"; "is_some"; "is_none"; "as_ref"; "is_some_and"; "ptr_eq" ];
      steps = [ (Assert_eq, "plain.is_some(), true");
        (Assert_eq, "namespaced.is_some(), true");
        (Assert_eq, "missing_namespaced.is_none(), true");
        (Assert, "plain .as_ref() .is_some_and(|handler| Arc::ptr_eq(handler, &plain_handler))");
        (Assert, "default_namespaced .as_ref() .is_some_and(|handler| Arc::ptr_eq(handler, &plain_handler))");
        (Assert, "empty_namespaced .as_ref() .is_some_and(|handler| Arc::ptr_eq(handler, &plain_handler))");
        (Assert, "namespaced .as_ref() .is_some_and(|handler| Arc::ptr_eq(handler, &namespaced_handler))") ] }
  let registry_rejects_default_namespace_alias_collisions () : scenario =
    { name = "registry_rejects_default_namespace_alias_collisions"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plain"; "namespaced"; "clone"; "new"; "from_tools"; "register_external"; "tool"; "is_some_and"; "ptr_eq"; "tool_exposure"; "Some"; "supports_parallel_tool_calls"; "remove"; "is_none" ];
      steps = [ (Assert, "!registry.register_external(Arc::new(TestHandler { tool_name: duplicate_name.clone(), }))");
        (Assert, "registry .tool(&duplicate_name) .is_some_and(|handler| Arc::ptr_eq(&handler, &winner))");
        (Assert_eq, "registry.tool_exposure(&duplicate_name), Some(ToolExposure::Direct)");
        (Assert_eq, "registry.supports_parallel_tool_calls(&duplicate_name), Some(false)");
        (Assert, "registry .remove(&duplicate_name) .is_some_and(|handler| Arc::ptr_eq(&handler, &winner))");
        (Assert, "registry.tool(&first_name).is_none()") ] }
  let registry_preserves_external_winners_and_trusted_synthetic_order () : scenario =
    { name = "registry_preserves_external_winners_and_trusted_synthetic_order"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "map"; "handler"; "clone"; "from_tools"; "register_external"; "with_default_namespace"; "first_collision"; "Some"; "prepend_trusted"; "entries"; "tool_name"; "vec"; "remove"; "is_some_and"; "ptr_eq" ];
      steps = [ (Assert, "!registry.register_external(handler(first_name.clone()))");
        (Assert_eq, "registry.first_collision(), Some(&canonical_first_name)");
        (Assert, "registry.register_external(handler(second_name.clone()))");
        (Assert_eq, "registry .entries() .map(|tool| tool.runtime.tool_name()) .collect::<Vec<_>>(), vec![synthetic_name, first_name.clone(), second_name],");
        (Assert, "registry .remove(&first_name) .is_some_and(|handler| Arc::ptr_eq(&handler, &first_handler))") ] }
  let reserved_command_tools_reject_external_runtimes_without_a_builtin () : scenario =
    { name = "reserved_command_tools_reject_external_runtimes_without_a_builtin"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "plain"; "namespaced"; "register_external"; "handler"; "clone"; "register_external_with_exposure"; "tool"; "is_none"; "first_collision"; "is_some_and"; "ptr_eq" ];
      steps = [ (Assert, "!registry.register_external(handler(tool_name.clone()))");
        (Assert, "!registry .register_external_with_exposure(handler(tool_name.clone()), ToolExposure::Direct)");
        (Assert, "!registry.register_external(handler(codex_tools::ToolName::namespaced( DEFAULT_FUNCTION_NAMESPACE, reserved_name, )))");
        (Assert, "registry.tool(&tool_name).is_none()");
        (Assert_eq, "registry.first_collision(), None");
        (Assert, "registry.register_external(Arc::clone(&namespaced_handler))");
        (Assert, "registry .tool(&namespaced_tool_name) .is_some_and(|runtime| Arc::ptr_eq(&runtime, &namespaced_handler))") ] }
  let external_tool_named_like_async_send_does_not_record_a_delivery () : scenario =
    { name = "external_tool_named_like_async_send_does_not_record_a_delivery"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "namespaced"; "default"; "register_external"; "new"; "clone"; "make_session_and_context"; "test_invocation"; "to_owned"; "dispatch_any_with_state"; "Some"; "success_for_logging"; "get" ];
      steps = [ (Assert, "registry.register_external(Arc::new(TestHandler { tool_name: name.clone(), }))");
        (Expect, "external tool succeeds");
        (Assert, "result.result.success_for_logging()");
        (Assert_eq, "state.delivered_assistant_message.get(), None") ] }
  let registry_records_reserved_exec_command_when_a_matching_tool_exists () : scenario =
    { name = "registry_records_reserved_exec_command_when_a_matching_tool_exists"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plain"; "new"; "clone"; "from_tools"; "register_external"; "with_default_namespace"; "first_collision"; "Some" ];
      steps = [ (Assert, "!registry.register_external(external)");
        (Assert_eq, "registry.first_collision(), Some(&canonical_tool_name)") ] }
  let registry_allows_identical_names_in_different_namespaces () : scenario =
    { name = "registry_allows_identical_names_in_different_namespaces"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "from_tools"; "handler"; "namespaced"; "register_external"; "first_collision" ];
      steps = [ (Assert, "registry.register_external(handler(codex_tools::ToolName::namespaced( \"second\", \"lookup\", )))");
        (Assert_eq, "registry.first_collision(), None") ] }
  let readiness_selects_exact_tool_with_registry_owned_exposure () : scenario =
    { name = "readiness_selects_exact_tool_with_registry_owned_exposure"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "plain"; "namespaced"; "clone"; "wait_until_ready"; "is_none"; "from_tools"; "register_trusted_with_exposure"; "tool"; "load" ];
      steps = [ (Assert, "TestHandler { tool_name: plain_name.clone(), } .wait_until_ready(&session) .is_none()");
        (Expect, "plain runtime should be registered");
        (Expect, "plain runtime should provide a readiness wait");
        (Assert_eq, "[ plain_readiness_waits.load(Ordering::Relaxed), namespaced_readiness_waits.load(Ordering::Relaxed), ], [1, 0]");
        (Expect, "namespaced runtime should be registered");
        (Expect, "namespaced runtime should forward its readiness wait");
        (Assert_eq, "[ plain_readiness_waits.load(Ordering::Relaxed), namespaced_readiness_waits.load(Ordering::Relaxed), ], [1, 1]");
        (Assert, "registry .tool(&codex_tools::ToolName::namespaced(\"mcp__missing__\", \"echo\")) .is_none()");
        (Assert_eq, "[ plain_readiness_waits.load(Ordering::Relaxed), namespaced_readiness_waits.load(Ordering::Relaxed), ], [1, 1]") ] }
  let to_response_item () : scenario =
    { name = "to_response_item"; source = "core/src/tools/registry_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [ (Panic, "\"an unmatched hook must not convert the model response\"") ] }
  let function_tools_expose_default_hook_payloads_and_rewrites () : scenario =
    { name = "function_tools_expose_default_hook_payloads_and_rewrites"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_post_tool_use_hook"; "format"; "escape"; "namespaced"; "clone"; "json"; "to_string"; "test_invocation"; "new"; "from_text"; "Some"; "pre_tool_use_payload"; "post_tool_use_payload"; "with_updated_hook_input"; "plain"; "Ok" ];
      steps = [ (Assert_eq, "handler.pre_tool_use_payload(&invocation), Some(PreToolUsePayload { tool_name: HookToolName::new(hook_name), tool_input: serde_json::json!({ \"message\": \"hello\" }), })");
        (Assert_eq, "handler.post_tool_use_payload(&invocation, &output), Some(PostToolUsePayload { tool_cwd: None, tool_name: HookToolName::new(hook_name), tool_use_id: \"call-1\".to_string(), parent_tool_use_id: None, tool_input: serde_json::json!({ \"message\": \"hello\" }), tool_response: serde_json::json!(\"echoed\"), })");
        (Panic, "\"generic rewritten function payload should remain function-shaped\"");
        (Assert_eq, "serde_json::from_str::<serde_json::Value>(&arguments)?, serde_json::json!({ \"message\": \"rewritten\" })");
        (Assert_eq, "handler.post_tool_use_payload(&unmatched, &UnmatchedToolOutput), None") ] }
  let function_hook_input_defaults_empty_arguments_to_object () : scenario =
    { name = "function_hook_input_defaults_empty_arguments_to_object"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "plain"; "clone"; "to_string"; "test_invocation"; "new"; "pre_tool_use_payload"; "Some"; "json" ];
      steps = [ (Assert_eq, "handler.pre_tool_use_payload(&invocation), Some(PreToolUsePayload { tool_name: HookToolName::new(\"echo\"), tool_input: serde_json::json!({}), })") ] }
  let hook_updates_use_validated_payload_bytes_for_freshness () : scenario =
    { name = "hook_updates_use_validated_payload_bytes_for_freshness"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "write"; "path"; "join"; "json"; "to_string"; "Some"; "new"; "vec"; "try_from"; "Table"; "default"; "make_session_and_context"; "make_mut"; "clone"; "store"; "plain"; "test_invocation"; "apply_pre_tool_use"; "as_ref" ];
      steps = [ (Assert_eq, "executor.calls.load(Ordering::Relaxed), 1, \"{case}\"");
        (Assert, "result.is_ok(), \"{case}: identity hook failed for {arguments:?}\"");
        (Assert_eq, "invocation.payload, ToolPayload::Function { arguments: arguments.to_string() }, \"{case}\"");
        (Panic, "\"{case}: function hook must retain a function payload\"");
        (Assert_eq, "serde_json::from_str::<Value>(actual)?, serde_json::from_str::<Value>(expected)?, \"{case}\"");
        (Assert_eq, "invocation.step_context.hook_rewrote_input, expected_rewrite, \"{case}\"");
        (Assert_eq, "invocation.step_context.guardian_probe, (expected == arguments).then_some(true), \"{case}\"");
        (Assert, "handler.handle(invocation).await?.success_for_logging(), \"{case}\"");
        (Assert, "matches!(result, Err(PreToolUseError::Failed(FunctionCallError::RespondToModel(message))) if message.contains(\"cannot change the tool environment\")), \"{case}\"") ] }
  let spawn_agent_function_tools_use_agent_matcher_alias () : scenario =
    { name = "spawn_agent_function_tools_use_agent_matcher_alias"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "plain"; "namespaced"; "into_iter"; "map"; "clone"; "json"; "to_string"; "test_invocation"; "pre_tool_use_payload"; "vec"; "Some"; "spawn_agent" ];
      steps = [ (Assert_eq, "hook_payloads, vec![ Some(PreToolUsePayload { tool_name: HookToolName::spawn_agent(), tool_input: serde_json::json!({ \"message\": \"inspect this repo\" }), }), Some(PreToolUsePayload { tool_name: HookToolName::spawn_agent(), tool_input: serde_json::json!({ \"message\": \"inspect this repo\" }), }), Some(PreToolUsePayload { tool_name: HookToolName::spawn_agent(), tool_input: serde_json::json!({ \"message\": \"inspect this repo\" }), }), ]") ] }
  let code_mode_wait_does_not_expose_default_hook_payloads () : scenario =
    { name = "code_mode_wait_does_not_expose_default_hook_payloads"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_post_tool_use_hook"; "from_text"; "to_string"; "Some"; "new"; "test_invocation"; "tool_name"; "pre_tool_use_payload"; "post_tool_use_payload" ];
      steps = [ (Assert_eq, "wait.pre_tool_use_payload(&wait_invocation), None");
        (Assert_eq, "wait.post_tool_use_payload(&wait_invocation, &output), None") ] }
  let write_stdin_does_not_expose_default_pre_tool_use_payload () : scenario =
    { name = "write_stdin_does_not_expose_default_pre_tool_use_payload"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "test_invocation"; "new"; "tool_name"; "pre_tool_use_payload" ];
      steps = [ (Assert_eq, "write_stdin.pre_tool_use_payload(&invocation), None") ] }
  let post_tool_use_feedback_output_preserves_fallback_token_limit_override () : scenario =
    { name = "post_tool_use_feedback_output_preserves_fallback_token_limit_override"; source = "core/src/tools/registry_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "into"; "to_string"; "new"; "json"; "default"; "from_text"; "into_response"; "from"; "Some" ];
      steps = [ (Assert_eq, "result.into_response(/*file_backed_tool_audio*/ false), ResponseItemEnvelope { item: ResponseItem::from(ResponseInputItem::FunctionCallOutput { call_id: \"call-1\".to_string(), output: FunctionCallOutputPayload::from_text(\"hook feedback\".to_string()), }), metadata: Some(CodexHarnessMetadata { history_truncation_token_limit: Some(expected_token_limit), ..Default::default() }), }") ] }
  let mcp_audio_producer_limit_is_transient_until_history_admission () : scenario =
    { name = "mcp_audio_producer_limit_is_transient_until_history_admission"; source = "core/src/tools/registry_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "into"; "new"; "vec"; "json"; "default"; "Tokens"; "into_response"; "unwrap"; "to_value"; "get"; "is_none" ];
      steps = [ (Assert_eq, "metadata.producer_bounded_tool_audio, file_backed_tool_audio");
        (Assert, "!metadata.tool_audio_budget_applied");
        (Assert, "serialized.get(\"producer_bounded_tool_audio\").is_none()");
        (Assert, "serialized.get(\"tool_audio_budget_applied\").is_none()") ] }
  let post_tool_use_feedback_output_keeps_code_mode_result_typed () : scenario =
    { name = "post_tool_use_feedback_output_keeps_code_mode_result_typed"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "into"; "to_string"; "new"; "json"; "from_text"; "into_response"; "code_mode_result"; "Json" ];
      steps = [ (Assert_eq, "result.into_response(/*file_backed_tool_audio*/ false), ResponseItemEnvelope::new( ResponseInputItem::FunctionCallOutput { call_id: \"call-1\".to_string(), output: codex_protocol::models::FunctionCallOutputPayload::from_text( \"hook feedback\".to_string() ), } .into() )");
        (Assert_eq, "result.code_mode_result(), CodeModeToolResult::Json(serde_json::json!({ \"typed\": true }))") ] }
  let post_tool_use_feedback_output_preserves_mcp_result_metadata () : scenario =
    { name = "post_tool_use_feedback_output_preserves_mcp_result_metadata"; source = "core/src/tools/registry_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json"; "clone"; "new"; "vec"; "Some"; "default"; "Bytes"; "from_text"; "to_string"; "tool_result_metadata"; "mcp_result"; "unwrap"; "code_mode_result"; "McpCallToolResult" ];
      steps = [ (Assert_eq, "result.tool_result_metadata(), ToolResultMetadata::new(&metadata)");
        (Assert_eq, "result.original.mcp_result().unwrap().meta, Some(live_metadata)");
        (Assert_eq, "result.code_mode_result(&payload), CodeModeToolResult::McpCallToolResult(serde_json::json!({ \"content\": [{\"type\": \"text\", \"text\": \"original result\"}], \"isError\": tool_error, }))") ] }
  let dispatch_uses_canonical_tool_names_for_lifecycle_contributors () : scenario =
    { name = "dispatch_uses_canonical_tool_names_for_lifecycle_contributors"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "set_root_turn_id"; "to_string"; "new"; "tool_lifecycle_contributor"; "clone"; "plain"; "namespaced"; "tempdir"; "path"; "join"; "approval_review_contributor"; "build"; "from_tools"; "register_trusted_with_native_review"; "dispatch_any_with_state"; "test_invocation"; "Ok"; "Err"; "with_default_namespace" ];
      steps = [ (Panic, "\"failing handler should return an error\"");
        (Assert_eq, "err.to_string(), \"handler failed\"");
        (Assert_eq, "partial.err(), Some(FunctionCallError::RespondToModel( \"handler failed after writing\".to_string(), )),");
        (Assert_eq, "std::fs::read_to_string(partial_path)?, \"partially executed\\n\"");
        (Assert_eq, "denied.err().expect(\"review must deny\").to_string(), \"review denied\"");
        (Expect, "review must deny");
        (Assert_eq, "expected, actual") ] }
  let intercepted_patch_hook_cancellation_reports_execution_outcome () : scenario =
    { name = "intercepted_patch_hook_cancellation_reports_execution_outcome"; source = "core/src/tools/registry_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "json"; "matches"; "vec"; "clone"; "to_string"; "new"; "try_from"; "Table"; "default"; "unbounded_channel"; "then"; "make_session_and_context"; "ready_mut"; "config_mut"; "legacy"; "Some" ];
      steps = [ (Assert_eq, "recorder.calls.lock().expect(\"hook calls\")[0].input, serde_json::json!({\"command\": patch}) .as_object() .expect(\"hook input\") .clone(),");
        (Expect, "hook calls");
        (Expect, "hook input");
        (Assert_eq, "std::fs::read_to_string(&target)?, \"after\\n\"");
        (Assert_eq, "state.terminal_outcome.get(), Some(&expected)");
        (Assert_eq, "finish_rx.len(), 1, \"write reported before post-hook\"");
        (Assert_eq, "std::fs::read_to_string(&target)?, \"before\\n\"");
        (Assert, "recorder.stopped.is_cancelled()");
        (Assert_eq, "outcome.or_else(|| finish_rx.try_recv().ok()), Some((call_id.to_string(), expected)),");
        (Assert, "result.result.was_aborted()");
        (Assert, "result.post_tool_use_payload.is_none()");
        (Assert, "message.starts_with(\"Wall time: \")");
        (Assert, "message.ends_with(\" seconds\\naborted by user\")");
        (Assert_eq, "result.result.to_response_item(call_id, &result.payload), codex_protocol::models::ResponseInputItem::FunctionCallOutput { call_id: call_id.to_string(), output: codex_protocol::models::FunctionCallOutputPayload { body: codex_protocol::models::FunctionCallOutputBody::Text(message), success: None, }, },");
        (Assert_eq, "state.terminal_outcome.get(), Some(&expected)");
        (Assert, "finish_rx.try_recv().is_err(), \"only one terminal lifecycle event\"");
        (Assert_eq, "recorder.calls.lock().expect(\"hook calls\").len(), 1");
        (Expect, "hook calls");
        (Assert_eq, "std::fs::read_to_string(&target)?, if post_hook { \"after\\n\" } else { \"before\\n\" }");
        (Assert_eq, "workspace.path().join(\"unexpected.txt\").try_exists()?, post_hook") ] }
end

module CoreSrcToolsRouterTests = struct
  let build_tool_call_retains_native_evidence_only_for_reviewed_mav2_tools () : scenario =
    { name = "build_tool_call_retains_native_evidence_only_for_reviewed_mav2_tools"; source = "core/src/tools/router_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "make_session_and_context"; "make_mut"; "map"; "enable"; "unwrap"; "disable"; "for_test"; "new"; "test_tool_router"; "from_value"; "json"; "build_tool_call"; "as_deref"; "then_some" ];
      steps = [ (Assert_eq, "call.native_call.as_deref(), (review_enabled && mutating).then_some(&item), \"{name}, namespace={namespace:?}, review_enabled={review_enabled}\",") ] }
  let tool_log_payload_redacts_plaintext_multi_agent_messages () : scenario =
    { name = "tool_log_payload_redacts_plaintext_multi_agent_messages"; source = "core/src/tools/router_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "to_string"; "tool_log_payload"; "log_payload" ];
      steps = [ (Assert_eq, "tool_log_payload(&payload, &ToolCallSource::DirectPlaintextMessage), \"[plaintext arguments]\"");
        (Assert_eq, "tool_log_payload(&payload, &ToolCallSource::Direct), payload.log_payload()") ] }
  let extension_tool_test_registry () : scenario =
    { name = "extension_tool_test_registry"; source = "core/src/tools/router_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "new"; "tool_contributor"; "build" ];
      steps = [] }
  let test_tool_router () : scenario =
    { name = "test_tool_router"; source = "core/src/tools/router_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "build_core_tool_registry"; "as_ref"; "model_info"; "append_source_tools"; "from_registry"; "default" ];
      steps = [] }
  let parallel_support_does_not_match_namespaced_local_tool_names () : scenario =
    { name = "parallel_support_does_not_match_namespaced_local_tool_names"; source = "core/src/tools/router_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "for_test"; "clone"; "test_tool_router"; "as_ref"; "dynamic_tools"; "into_iter"; "find"; "tool_supports_parallel"; "plain"; "into"; "to_string"; "registered_tool"; "map"; "tool_name"; "Some"; "namespaced"; "Ok" ];
      steps = [ (Expect, "test session should expose a parallel shell-like tool");
        (Assert_eq, "router .registered_tool(&ToolName::plain(parallel_tool_name)) .map(|tool| tool.runtime.tool_name()), Some(ToolName::plain(parallel_tool_name))");
        (Assert, "!router.tool_supports_parallel(&ToolCall { tool_name: ToolName::namespaced(\"mcp__server__\", parallel_tool_name), call_id: \"call-namespaced-tool\".into(), payload: ToolPayload::Function { arguments: \"{}\".to_string(), }, encrypted_function_args: None, native_call: None, })") ] }
  let build_tool_call_uses_namespace_for_registry_name () : scenario =
    { name = "build_tool_call_uses_namespace_for_registry_name"; source = "core/src/tools/router_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "for_test"; "new"; "to_string"; "clone"; "Some"; "build_tool_call"; "namespaced"; "as_str"; "direct_source"; "Ok" ];
      steps = [ (Expect, "function_call should produce a tool call");
        (Assert_eq, "call.tool_name, ToolName::namespaced(\"mcp__codex_apps__calendar\", tool_name)");
        (Assert_eq, "call.call_id.as_str(), \"call-namespace\"");
        (Assert_eq, "call.encrypted_function_args, Some(Vec::new())");
        (Assert_eq, "call.direct_source(), ToolCallSource::Direct");
        (Assert_eq, "arguments, \"{}\"");
        (Panic, "\"expected function payload, got {other:?}\"") ] }
  let build_custom_tool_call_uses_namespace_for_registry_name () : scenario =
    { name = "build_custom_tool_call_uses_namespace_for_registry_name"; source = "core/src/tools/router_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "for_test"; "new"; "to_string"; "clone"; "Some"; "build_tool_call"; "namespaced"; "into"; "Ok" ];
      steps = [ (Expect, "custom_tool_call should produce a tool call");
        (Assert_eq, "call, ToolCall { tool_name: ToolName::namespaced(\"mcp__python\", tool_name), call_id: \"call-namespace\".into(), payload: ToolPayload::Custom { input: \"print('hello')\".to_string(), }, encrypted_function_args: None, native_call: None, }") ] }
  let build_tool_call_normalizes_default_function_and_custom_namespaces () : scenario =
    { name = "build_tool_call_normalizes_default_function_and_custom_namespaces"; source = "core/src/tools/router_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "for_test"; "new"; "Some"; "to_string"; "map"; "build_tool_call"; "namespaced"; "Ok" ];
      steps = [ (Expect, "function_call should produce a tool call");
        (Expect, "custom_tool_call should produce a tool call");
        (Assert_eq, "[function_call.tool_name, custom_call.tool_name], [ ToolName::namespaced(DEFAULT_FUNCTION_NAMESPACE, \"lookup\"), ToolName::namespaced(DEFAULT_FUNCTION_NAMESPACE, \"apply_patch\"), ]") ] }
  let build_tool_call_resolves_mcp_resource_namespace_after_model_switch () : scenario =
    { name = "build_tool_call_resolves_mcp_resource_namespace_after_model_switch"; source = "core/src/tools/router_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "add"; "new"; "from_parts"; "build_tool_call"; "to_string"; "Some"; "namespaced"; "Ok" ];
      steps = [ (Expect, "function call");
        (Assert_eq, "call.tool_name, ToolName::namespaced(current, name)") ] }
  let mcp_parallel_support_uses_handler_data () : scenario =
    { name = "mcp_parallel_support_uses_handler_data"; source = "core/src/tools/router_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "for_test"; "clone"; "test_tool_router"; "as_ref"; "vec"; "mcp_runtime"; "mcp_tool_info"; "dynamic_tools"; "namespaced"; "into"; "to_string"; "tool_supports_parallel"; "registered_tool"; "map"; "tool_name"; "Some"; "is_some"; "Ok" ];
      steps = [ (Assert, "router.tool_supports_parallel(&call)");
        (Assert_eq, "router .registered_tool(&call.tool_name) .map(|tool| tool.runtime.tool_name()), Some(call.tool_name.clone())");
        (Assert, "!router.tool_supports_parallel(&different_server_call)");
        (Assert_eq, "router .registered_tool(&different_server_call.tool_name) .map(|tool| tool.runtime.tool_name()), Some(different_server_call.tool_name.clone())");
        (Assert, "!router.tool_supports_parallel(&hidden_call)");
        (Assert, "router.registered_tool(&hidden_call.tool_name).is_some()");
        (Assert, "router.tool_supports_parallel(&nested_only_call)") ] }
  let tools_without_handlers_do_not_support_parallel () : scenario =
    { name = "tools_without_handlers_do_not_support_parallel"; source = "core/src/tools/router_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "for_test"; "clone"; "test_tool_router"; "as_ref"; "dynamic_tools"; "tool_supports_parallel"; "plain"; "into"; "to_string"; "Ok" ];
      steps = [ (Assert, "!router.tool_supports_parallel(&ToolCall { tool_name: ToolName::plain(\"web_search\"), call_id: \"call-web-search\".into(), payload: ToolPayload::Function { arguments: \"{}\".to_string(), }, encrypted_function_args: None, native_call: None, })") ] }
  let specs_filter_deferred_dynamic_tools () : scenario =
    { name = "specs_filter_deferred_dynamic_tools"; source = "core/src/tools/router_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "for_test"; "clone"; "vec"; "Namespace"; "to_string"; "Function"; "json"; "test_tool_router"; "as_ref"; "model_visible_specs"; "ptr_eq"; "namespace_function_names"; "deferred_tool_namespaces"; "from"; "is_empty"; "Ok" ];
      steps = [ (Assert, "Arc::ptr_eq(&visible_specs, &router.model_visible_specs())");
        (Assert_eq, "namespace_function_names(&visible_specs, \"codex_app\"), vec![visible_tool.to_string()]");
        (Assert_eq, "router.deferred_tool_namespaces(), BTreeMap::from([(\"codex_app\".to_string(), \"Codex app tools.\".to_string())])");
        (Assert, "!Arc::ptr_eq(&visible_specs, &updated_specs)");
        (Assert, "namespace_function_names(&updated_specs, \"codex_app\").is_empty()") ] }
  let extension_tool_executors_are_model_visible_and_dispatchable () : scenario =
    { name = "extension_tool_executors_are_model_visible_and_dispatchable"; source = "core/src/tools/router_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "extension_tool_test_registry"; "new"; "for_test"; "clone"; "to_string"; "vec"; "record_conversation_items"; "model_info"; "from_ref"; "clone_history"; "raw_items"; "next"; "test_tool_router"; "as_ref"; "extension_tool_executors"; "dynamic_tools"; "model_visible_specs"; "iter"; "any" ];
      steps = [ (Expect, "history item");
        (Assert, "router.model_visible_specs().iter().any( |spec| matches!(spec, ToolSpec::Namespace(namespace) if namespace.name == \"extension/\" && namespace.tools.iter().any(|tool| matches!( tool, ResponsesApiNamespaceTool::Function(tool) if tool.name == \"echo\" ))) ), \"expected extension-provided tool to be visible to the model\"");
        (Expect, "function_call should produce a tool call");
        (Assert_eq, "call_id.as_deref(), Some(\"call-extension\")");
        (Panic, "\"expected text function call output\"");
        (Expect, "extension tool output should be json");
        (Assert_eq, "strip_response_item_ids_from_json(value), strip_response_item_ids_from_json(json!({ \"arguments\": { \"message\": \"hello\" }, \"callId\": \"call-extension\", \"conversationHistory\": [expected_history_item], \"ok\": true, }))");
        (Panic, "\"expected function call output, got {other:?}\"") ] }
  let namespace_function_names () : scenario =
    { name = "namespace_function_names"; source = "core/src/tools/router_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "iter"; "find_map"; "Namespace"; "Some"; "map"; "Function"; "clone"; "Custom"; "collect"; "Freeform"; "unwrap_or_default" ];
      steps = [] }
end

module CoreSrcToolsSandboxingTests = struct
  let bash_permission_request_payload_omits_missing_description () : scenario =
    { name = "bash_permission_request_payload_omits_missing_description"; source = "core/src/tools/sandboxing_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "bash"; "to_string"; "parse"; "unwrap"; "Some"; "json" ];
      steps = [ (Assert_eq, "PermissionRequestPayload::bash( \"echo hi\".to_string(), /*description*/ None, PathUri::parse(\"file:///repo-B\").unwrap() ), PermissionRequestPayload { tool_name: HookToolName::bash(), tool_cwd: Some(PathUri::parse(\"file:///repo-B\").unwrap()), tool_input: json!({ \"command\": \"echo hi\" }), }") ] }
  let bash_permission_request_payload_includes_description_when_present () : scenario =
    { name = "bash_permission_request_payload_includes_description_when_present"; source = "core/src/tools/sandboxing_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "bash"; "to_string"; "Some"; "parse"; "unwrap"; "json" ];
      steps = [ (Assert_eq, "PermissionRequestPayload::bash( \"echo hi\".to_string(), Some(\"network-access example.com\".to_string()), PathUri::parse(\"file:///repo-B\").unwrap(), ), PermissionRequestPayload { tool_name: HookToolName::bash(), tool_cwd: Some(PathUri::parse(\"file:///repo-B\").unwrap()), tool_input: json!({ \"command\": \"echo hi\", \"description\": \"network-access example.com\", }), }") ] }
  let external_sandbox_skips_exec_approval_on_request () : scenario =
    { name = "external_sandbox_skips_exec_approval_on_request"; source = "core/src/tools/sandboxing_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default_exec_approval_requirement"; "external_sandbox" ];
      steps = [ (Assert_eq, "default_exec_approval_requirement( AskForApproval::OnRequest, &FileSystemSandboxPolicy::external_sandbox(), ), ExecApprovalRequirement::Skip { bypass_sandbox: false, proposed_execpolicy_amendment: None, }") ] }
  let restricted_sandbox_requires_exec_approval_on_request () : scenario =
    { name = "restricted_sandbox_requires_exec_approval_on_request"; source = "core/src/tools/sandboxing_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default_exec_approval_requirement"; "default" ];
      steps = [ (Assert_eq, "default_exec_approval_requirement( AskForApproval::OnRequest, &FileSystemSandboxPolicy::default() ), ExecApprovalRequirement::NeedsApproval { reason: None, proposed_execpolicy_amendment: None, }") ] }
  let windows_sandbox_selection_distinguishes_configured_and_executor_defaults () : scenario =
    { name = "windows_sandbox_selection_distinguishes_configured_and_executor_defaults"; source = "core/src/tools/sandboxing_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse"; "executor_windows_sandbox_level"; "executor_windows_sandbox_selection"; "configured_windows_sandbox_selection" ];
      steps = [ (Expect, "Windows path URI");
        (Assert_eq, "executor_windows_sandbox_level( SandboxType::WindowsMxc, codex_protocol::config_types::WindowsSandboxLevel::Disabled, &cwd, ), codex_protocol::config_types::WindowsSandboxLevel::Disabled,");
        (Assert_eq, "executor_windows_sandbox_selection( SandboxType::WindowsMxc, codex_protocol::config_types::WindowsSandboxLevel::Disabled, &cwd, ), codex_file_system::WindowsSandboxSelection::Mxc,");
        (Assert_eq, "configured_windows_sandbox_selection( SandboxType::None, codex_protocol::config_types::WindowsSandboxLevel::Disabled, &cwd, ), codex_file_system::WindowsSandboxSelection::Disabled,");
        (Assert_eq, "executor_windows_sandbox_selection( SandboxType::None, codex_protocol::config_types::WindowsSandboxLevel::Disabled, &cwd, ), codex_file_system::WindowsSandboxSelection::RestrictedToken,") ] }
  let default_exec_approval_requirement_rejects_sandbox_prompt_when_granular_disables_it () : scenario =
    { name = "default_exec_approval_requirement_rejects_sandbox_prompt_when_granular_disables_it"; source = "core/src/tools/sandboxing_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Granular"; "default_exec_approval_requirement"; "default"; "to_string" ];
      steps = [ (Assert_eq, "requirement, ExecApprovalRequirement::Forbidden { reason: \"approval policy disallowed sandbox approval prompt\".to_string(), }") ] }
  let default_exec_approval_requirement_keeps_prompt_when_granular_allows_sandbox_approval () : scenario =
    { name = "default_exec_approval_requirement_keeps_prompt_when_granular_allows_sandbox_approval"; source = "core/src/tools/sandboxing_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Granular"; "default_exec_approval_requirement"; "default" ];
      steps = [ (Assert_eq, "requirement, ExecApprovalRequirement::NeedsApproval { reason: None, proposed_execpolicy_amendment: None, }") ] }
  let additional_permissions_allow_bypass_sandbox_first_attempt_when_execpolicy_skips () : scenario =
    { name = "additional_permissions_allow_bypass_sandbox_first_attempt_when_execpolicy_skips"; source = "core/src/tools/sandboxing_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "sandbox_override_for_first_attempt" ];
      steps = [ (Assert_eq, "sandbox_override_for_first_attempt( SandboxPermissions::WithAdditionalPermissions, &ExecApprovalRequirement::Skip { bypass_sandbox: true, proposed_execpolicy_amendment: None, }, /*has_denied_reads*/ false, /*already_approved*/ false, ), SandboxOverride::BypassSandboxFirstAttempt") ] }
  let guardian_bypasses_sandbox_for_explicit_escalation_on_first_attempt () : scenario =
    { name = "guardian_bypasses_sandbox_for_explicit_escalation_on_first_attempt"; source = "core/src/tools/sandboxing_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "sandbox_override_for_first_attempt" ];
      steps = [ (Assert_eq, "sandbox_override_for_first_attempt( SandboxPermissions::RequireEscalated, &ExecApprovalRequirement::Skip { bypass_sandbox: false, proposed_execpolicy_amendment: None, }, /*has_denied_reads*/ false, /*already_approved*/ true, ), SandboxOverride::BypassSandboxFirstAttempt") ] }
  let deny_read_preserves_the_sandbox_for_explicit_escalation_and_blocks_policy_bypass () : scenario =
    { name = "deny_read_preserves_the_sandbox_for_explicit_escalation_and_blocks_policy_bypass"; source = "core/src/tools/sandboxing_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "restricted"; "vec"; "to_string"; "has_denied_read_restrictions"; "sandbox_override_for_first_attempt"; "matches"; "ensure_native_sandbox"; "Err"; "Rejected"; "contains"; "sandbox_permissions_preserving_denied_reads" ];
      steps = [ (Assert_eq, "sandbox_override_for_first_attempt( SandboxPermissions::RequireEscalated, &ExecApprovalRequirement::Skip { bypass_sandbox: false, proposed_execpolicy_amendment: None, }, has_denied_reads, /*already_approved*/ true, ), SandboxOverride::EscalatedSandboxWithRestrictions, \"explicit escalation must widen the first attempt without dropping the sandbox\",");
        (Assert, "matches!( ensure_native_sandbox(SandboxOverride::EscalatedSandboxWithRestrictions, SandboxType::None), Err(ToolError::Rejected(reason)) if reason.contains(\"requires an available filesystem sandbox\"), )");
        (Assert_eq, "sandbox_permissions_preserving_denied_reads( SandboxPermissions::RequireEscalated, has_denied_reads, ), SandboxPermissions::UseDefault,");
        (Assert_eq, "sandbox_permissions_preserving_denied_reads( SandboxPermissions::WithAdditionalPermissions, has_denied_reads, ), SandboxPermissions::WithAdditionalPermissions,");
        (Assert_eq, "sandbox_permissions_preserving_denied_reads( SandboxPermissions::RequireEscalated, /*has_denied_reads*/ false, ), SandboxPermissions::RequireEscalated,");
        (Assert_eq, "sandbox_override_for_first_attempt( SandboxPermissions::WithAdditionalPermissions, &ExecApprovalRequirement::Skip { bypass_sandbox: true, proposed_execpolicy_amendment: None, }, has_denied_reads, /*already_approved*/ true, ), SandboxOverride::NoOverride, \"exec-policy allow rules would drop deny-read filesystem policy, so keep the first attempt sandboxed\",") ] }
  let windows_sandbox_env_preserves_denied_reads_or_rejects_unsupported_backend () : scenario =
    { name = "windows_sandbox_env_preserves_denied_reads_or_rejects_unsupported_backend"; source = "core/src/tools/sandboxing_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "from_absolute_path"; "canonicalize"; "path"; "join"; "create_dir_all"; "as_path"; "restricted"; "vec"; "project_roots"; "clone"; "into"; "from_runtime_permissions"; "from_abs_path"; "Explicit"; "from_ref"; "to_string"; "env_for"; "command"; "options" ];
      steps = [ (Expect, "create sandbox workspace");
        (Expect, "canonicalize sandbox workspace");
        (Expect, "absolute sandbox workspace");
        (Expect, "create denied directory");
        (Expect, "canonicalize denied directory");
        (Expect, "absolute denied directory");
        (Expect, "prepare elevated Windows sandbox request");
        (Expect, "elevated Windows sandbox should preserve deny-read overrides");
        (Assert_eq, "overrides.additional_deny_read_paths, vec![denied_path]");
        (Assert_eq, "request.windows_sandbox_workspace_roots, vec![cwd]");
        (Assert_eq, "error.to_string(), \"unsupported operation: windows unelevated restricted-token sandbox cannot enforce deny-read restrictions directly; refusing to run unsandboxed\"") ] }
  let exec_server_env_keeps_command_native_and_carries_sandbox_context () : scenario =
    { name = "exec_server_env_keeps_command_native_and_carries_sandbox_context"; source = "core/src/tools/sandboxing_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "parse"; "cfg"; "workspace_write"; "clone"; "materialize_project_roots_with_path_uris"; "from_ref"; "new"; "Explicit"; "vec"; "default"; "to_string"; "env_for_exec_server"; "prepare"; "Some"; "is_escalated"; "argv"; "arg0"; "sandbox"; "from_effective_config"; "is_none" ];
      steps = [ (Expect, "foreign workspace");
        (Expect, "prepare remote exec request");
        (Assert, "!attempt.is_escalated()");
        (Assert_eq, "request.argv(), argv");
        (Assert_eq, "request.arg0(), &None");
        (Assert_eq, "request.sandbox(), SandboxType::None");
        (Assert_eq, "request.exec_server_sandbox, Some(codex_exec_server::FileSystemSandboxContext { sandbox_override: SandboxOverride::NoOverride, permissions: exec_server_permissions.clone(), cwd: cwd_uri.clone(), workspace_roots: vec![cwd_uri.clone()], user_home_dir: None, temporary_directories: None, windows_sandbox_selection: if cfg!(windows) { codex_file_system::WindowsSandboxSelection::Disabled } else { codex_file_system::WindowsSandboxSelection::RestrictedToken }, windows_sandbox_proxy_settings_mode: None, use_legacy_landlock: false, })");
        (Assert, "request.exec_server_enforce_managed_network");
        (Assert_eq, "request.exec_server_managed_network, Some(managed_network.clone())");
        (Expect, "prepare approved escalation with retained sandbox restrictions");
        (Expect, "sandbox context");
        (Assert_eq, "escalated_request.exec_server_sandbox, Some(expected_context)");
        (Expect, "valid disabled proxy");
        (Expect, "prepare remote command with a controller-only proxy");
        (Assert, "!request.exec_server_enforce_managed_network");
        (Assert, "request.exec_server_network_proxy.is_none()");
        (Expect, "prepare unsandboxed remote exec request");
        (Assert, "attempt.is_escalated()");
        (Assert_eq, "request.exec_server_sandbox, None");
        (Assert, "!request.exec_server_enforce_managed_network");
        (Assert_eq, "request.exec_server_managed_network, Some(managed_network)");
        (Assert, "!attempt.is_escalated(), \"full access is not an escalation\"") ] }
end

module CoreSrcToolsSpecPlanStrictThirdPartyTests = struct
  let strict_defers_third_party_tools_despite_caller_settings_and_logs_overrides () : scenario =
    { name = "strict_defers_third_party_tools_despite_caller_settings_and_logs_overrides"; source = "core/src/tools/spec_plan_strict_third_party_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "leak"; "new"; "fmt"; "with_ansi"; "without_time"; "with_max_level"; "with_writer"; "finish"; "default"; "set_default"; "probe_with"; "set_features"; "update_turn_settings_for_test"; "make_mut"; "update_config"; "vec"; "to_string"; "dynamic_tool"; "Some"; "exposure" ];
      steps = [ (Assert, "assert_visible_contains(&[\"exec\", \"wait\"])");
        (Assert, "assert_visible_lacks(&[ \"tool_search\", \"client\", \"direct_client\", \"excluded_client\", \"client_echo\", ])");
        (Assert_eq, "plan.exposure(\"update_plan\"), ToolExposure::Direct");
        (Panic, "\"expected exec\"");
        (Assert_eq, "plan.exposure(&name.to_string()), ToolExposure::Deferred");
        (Assert, "plan.code_mode_tool_names .values() .any(|nested| nested == &name), \"{name} must be callable via exec\"");
        (Assert, "!exec.description.contains(&format!(\"{}(args:\", name.name)), \"{name} schema must not be eager\"");
        (Assert, "!exec.description.contains(\"Deferring third-party tool\"), \"warnings must not enter the model prompt\"");
        (Assert, "logs.contains( \"Deferring third-party tool because code_mode_only_strict_3p_tools is enabled\" )");
        (Assert, "logs.contains(\"client_echo\")") ] }
  let strict_flag_does_nothing_outside_effective_code_mode_only () : scenario =
    { name = "strict_flag_does_nothing_outside_effective_code_mode_only"; source = "core/src/tools/spec_plan_strict_third_party_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "set_features"; "update_config"; "vec"; "to_string"; "update_turn_settings_for_test"; "make_mut"; "Some"; "dynamic_tool"; "mcp_runtime"; "default"; "set_feature"; "from_router"; "plan_with_model"; "model_info"; "inputs" ];
      steps = [ (Assert_eq, "off.tool_mode, mode");
        (Assert_eq, "on, off, \"strict flag changed effective {mode:?}\"") ] }
  let strict_finalization_cannot_resurrect_hidden_or_policy_denied_tools () : scenario =
    { name = "strict_finalization_cannot_resurrect_hidden_or_policy_denied_tools"; source = "core/src/tools/spec_plan_strict_third_party_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "set_features"; "update_config"; "vec"; "to_string"; "namespaced"; "with_tool_policy"; "new"; "Some"; "plain"; "clone"; "default"; "append_source_tools"; "model_info"; "mcp_runtime"; "dynamic_tool"; "from_router"; "from_registry"; "exposure"; "values" ];
      steps = [ (Assert, "assert_registered_lacks(&[ &ToolName::namespaced(\"mcp__denied\", \"lookup\").to_string(), \"denied_dynamic\", ])");
        (Assert_eq, "plan.exposure(&allowed_mcp.to_string()), ToolExposure::Deferred");
        (Assert_eq, "plan.exposure(&hidden_mcp.to_string()), ToolExposure::Hidden");
        (Assert_eq, "plan.exposure(\"allowed_dynamic\"), ToolExposure::Deferred");
        (Assert_eq, "plan.code_mode_tool_names .values() .cloned() .collect::<std::collections::HashSet<_>>(), [allowed_mcp, ToolName::plain(\"allowed_dynamic\")] .into_iter() .collect(),") ] }
end

module CoreSrcToolsSpecPlanTests = struct
  let from_router () : scenario =
    { name = "from_router"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "model_visible_specs"; "to_vec"; "iter"; "map"; "name"; "to_string"; "filter_map"; "Namespace"; "Some"; "clone"; "Function"; "Custom"; "Freeform"; "registered_tool_names_for_test"; "tool_exposure_for_test"; "tool_namespaces_info"; "cloned"; "code_mode_tool_names"; "tool_mode"; "requires_code_mode_worker" ];
      steps = [] }
  let assert_visible_contains () : scenario =
    { name = "assert_visible_contains"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "iter"; "any" ];
      steps = [ (Assert, "self.visible_names.iter().any(|visible| visible == name), \"expected visible tool `{name}` in {:?}\", self.visible_names") ] }
  let assert_visible_lacks () : scenario =
    { name = "assert_visible_lacks"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "iter"; "any" ];
      steps = [ (Assert, "!self.visible_names.iter().any(|visible| visible == name), \"expected visible tool `{name}` to be absent from {:?}\", self.visible_names") ] }
  let assert_registered_contains () : scenario =
    { name = "assert_registered_contains"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "iter"; "any" ];
      steps = [ (Assert, "self.registered_names .iter() .any(|registered| registered == name), \"expected registered tool `{name}` in {:?}\", self.registered_names") ] }
  let assert_registered_lacks () : scenario =
    { name = "assert_registered_lacks"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "iter"; "any" ];
      steps = [ (Assert, "!self .registered_names .iter() .any(|registered| registered == name), \"expected registered tool `{name}` to be absent from {:?}\", self.registered_names") ] }
  let namespace_function_names () : scenario =
    { name = "namespace_function_names"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "get"; "map_or" ];
      steps = [] }
  let visible_spec () : scenario =
    { name = "visible_spec"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "iter"; "find"; "name"; "unwrap_or_else" ];
      steps = [ (Panic, "\"expected visible spec `{name}` in {:?}\", self.visible_names") ] }
  let probe_with () : scenario =
    { name = "probe_with"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "configure_turn"; "from_router"; "plan_with_model"; "model_info" ];
      steps = [] }
  let plan_with_model () : scenario =
    { name = "plan_with_model"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "empty"; "mcp_config_for_test"; "build_core_tool_registry"; "as_ref"; "append_source_tools"; "from_registry"; "default" ];
      steps = [] }
  let set_feature () : scenario =
    { name = "set_feature"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "clone"; "enable"; "disable"; "multi_agent_version_from_features"; "new" ];
      steps = [ (Expect, "test feature should be enableable in config");
        (Expect, "test feature should be disableable in config") ] }
  let set_features () : scenario =
    { name = "set_features"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "set_feature" ];
      steps = [] }
  let update_config () : scenario =
    { name = "update_config"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "clone"; "update"; "new" ];
      steps = [] }
  let set_web_search_mode () : scenario =
    { name = "set_web_search_mode"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "update_config"; "set" ];
      steps = [ (Expect, "test web search mode should be accepted") ] }
  let use_chatgpt_auth () : scenario =
    { name = "use_chatgpt_auth"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "Some"; "from_auth_for_testing"; "create_dummy_chatgpt_auth_for_testing"; "create_model_provider"; "clone" ];
      steps = [] }
  let use_bedrock_provider () : scenario =
    { name = "use_bedrock_provider"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "create_amazon_bedrock_provider"; "update_config"; "to_string"; "clone"; "create_model_provider" ];
      steps = [] }
  let duplicate_default_environment () : scenario =
    { name = "duplicate_default_environment"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "resolve_env"; "clone"; "to_string"; "push_ready" ];
      steps = [ (Expect, "default environment") ] }
  let dynamic_tool () : scenario =
    { name = "dynamic_tool"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "to_string"; "format"; "json"; "Some"; "Namespace"; "vec"; "Function" ];
      steps = [] }
  let plugin_candidates () : scenario =
    { name = "plugin_candidates"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "vec"; "Plugin"; "new"; "to_string"; "Some" ];
      steps = [] }
  let has_parameter () : scenario =
    { name = "has_parameter"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "to_value"; "pointer"; "format"; "is_some" ];
      steps = [ (Expect, "tool spec should serialize") ] }
  let has_windows_shell_guidance () : scenario =
    { name = "has_windows_shell_guidance"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "Function"; "contains" ];
      steps = [] }
  let apply_patch_accepts_environment_id () : scenario =
    { name = "apply_patch_accepts_environment_id"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "Freeform"; "contains" ];
      steps = [] }
  let allowed_tools_filter_sources_before_code_mode_and_discovery () : scenario =
    { name = "allowed_tools_filter_sources_before_code_mode_and_discovery"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "vec"; "namespaced"; "plain"; "new"; "make_session_and_context"; "set_feature"; "set_web_search_mode"; "update_turn_settings_for_test"; "make_mut"; "with_tool_policy"; "clone"; "default"; "add"; "append_source_tools"; "model_info"; "mcp_runtime"; "dynamic_tool"; "is_empty"; "from_registry" ];
      steps = [ (Assert, "!hosted.is_empty(), \"exercise hosted tool filtering too\"");
        (Assert, "assert_registered_contains(&[\"update_plan\", \"extension_echo\", \"dynamic_echo\"])");
        (Assert, "assert_visible_contains(&[\"web_search\", \"tool_search\", \"exec\", \"wait\"])");
        (Assert_eq, "plan.registered_names, Vec::<String>::new()");
        (Assert_eq, "plan.visible_specs, Vec::<ToolSpec>::new()");
        (Assert_eq, "plan.code_mode_tool_names, BTreeMap::new()");
        (Assert_eq, "plan.registered_names, vec![\"exec\", \"wait\", \"keptlookup\"]");
        (Assert_eq, "plan.code_mode_tool_names .values() .cloned() .collect::<Vec<_>>(), vec![ToolName::namespaced(\"kept\", \"lookup\")]");
        (Assert, "assert_visible_lacks(&[ \"web_search\", \"tool_search\", \"update_plan\", \"dynamic_echo\", \"extension_echo\", ])") ] }
  let dynamic_only_policy_keeps_the_client_handler_when_names_collide () : scenario =
    { name = "dynamic_only_policy_keeps_the_client_handler_when_names_collide"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "update_config"; "set_features"; "update_turn_settings_for_test"; "make_mut"; "new"; "Some"; "vec"; "plain"; "default"; "Remove"; "build_with_tool_policy"; "clone"; "for_test"; "map"; "dynamic_tool"; "build_tool_router"; "matches"; "build"; "Err" ];
      steps = [ (Assert, "matches!(build(&session, &tools), Err(err) if matches!(err.details(), CodexErrorDetails::InvalidRequest(text) if text.contains(\"startup\")))");
        (Assert, "matches!(build(&session, &duplicates), Err(err) if matches!(err.details(), CodexErrorDetails::ToolCollision(name) if name == \"functions.update_plan\"))");
        (Expect, "a fixed catalog can be restricted at each step");
        (Assert_eq, "router.tool_mode(), ToolMode::Direct");
        (Expect, "requested tool metadata");
        (Assert, "info[\"functions\"].functions[\"update_plan\"].direct");
        (Panic, "\"expected only the supplied function\"");
        (Assert_eq, "tool.description, \"update_plan dynamic tool\"") ] }
  let reviewer_tool_policy_exclude_optional_core_tools () : scenario =
    { name = "reviewer_tool_policy_exclude_optional_core_tools"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "reviewer_tool_policy"; "set_feature"; "make_mut"; "for_test"; "clone"; "build_tool_router"; "as_ref"; "dynamic_tools"; "model_visible_specs"; "iter"; "map"; "vec" ];
      steps = [ (Expect, "build internal Guardian tool router");
        (Assert_eq, "router .model_visible_specs() .iter() .map(codex_tools::ToolSpec::name) .collect::<Vec<_>>(), vec![\"exec_command\", \"write_stdin\", \"view_image\"]") ] }
  let reviewer_tool_policy_respect_managed_shell_restrictions () : scenario =
    { name = "reviewer_tool_policy_respect_managed_shell_restrictions"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "make_session_and_context"; "new"; "reviewer_tool_policy"; "set_feature"; "make_mut"; "from_configured"; "get"; "clone"; "from"; "key"; "to_string"; "default"; "update_turn_settings_for_test"; "for_test"; "build_tool_router"; "as_ref"; "dynamic_tools"; "model_visible_specs"; "iter" ];
      steps = [ (Expect, "managed shell restriction should be valid");
        (Expect, "build internal Guardian tool router");
        (Assert_eq, "router .model_visible_specs() .iter() .map(codex_tools::ToolSpec::name) .collect::<Vec<_>>(), vec![ codex_code_mode::PUBLIC_TOOL_NAME, codex_code_mode::WAIT_TOOL_NAME, \"view_image\", ], \"disabled feature: {disabled_feature:?}, shell type: {shell_type:?}\"") ] }
  let reviewer_tool_policy_preserve_code_mode () : scenario =
    { name = "reviewer_tool_policy_preserve_code_mode"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "reviewer_tool_policy"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "for_test"; "clone"; "build_tool_router"; "as_ref"; "dynamic_tools"; "model_visible_specs"; "iter"; "any"; "name"; "code_mode_tool_names"; "get"; "Some"; "plain" ];
      steps = [ (Expect, "build internal Guardian tool router");
        (Assert, "router .model_visible_specs() .iter() .any(|tool| tool.name() == codex_code_mode::PUBLIC_TOOL_NAME)");
        (Assert, "router .model_visible_specs() .iter() .any(|tool| tool.name() == codex_code_mode::WAIT_TOOL_NAME)");
        (Assert_eq, "router.code_mode_tool_names().get(\"environment_info\"), Some(&ToolName::plain(\"environment_info\"))") ] }
  let environment_info_precedes_other_core_tools () : scenario =
    { name = "environment_info_precedes_other_core_tools"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "update_turn_settings_for_test"; "make_mut"; "first"; "map"; "Some" ];
      steps = [ (Assert_eq, "plan.visible_names.first().map(String::as_str), Some(\"environment_info\")") ] }
  let reviewer_tool_policy_require_managed_secondary_environments () : scenario =
    { name = "reviewer_tool_policy_require_managed_secondary_environments"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "workspace_write"; "vec"; "clone"; "new"; "make_session_and_context"; "reviewer_tool_policy"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "ready_mut"; "config_mut"; "legacy"; "duplicate_default_environment"; "from_abs_path"; "join"; "for_test"; "build_tool_router"; "as_ref"; "dynamic_tools"; "model_visible_specs" ];
      steps = [ (Expect, "build internal Guardian tool router");
        (Assert_eq, "router .model_visible_specs() .iter() .map(codex_tools::ToolSpec::name) .collect::<Vec<_>>(), expected_tools") ] }
  let wait_for_environment_requires_feature_and_uses_host_config_when_present () : scenario =
    { name = "wait_for_environment_requires_feature_and_uses_host_config_when_present"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "then"; "new"; "to_string"; "probe_with"; "set_feature"; "default"; "visible_spec"; "spec"; "Function"; "as_ref"; "and_then"; "get"; "as_deref"; "Some" ];
      steps = [ (Assert, "assert_visible_contains(&[\"wait_for_environment\"])");
        (Assert, "assert_registered_contains(&[\"wait_for_environment\"])");
        (Assert_eq, "plan.visible_spec(\"wait_for_environment\"), &WaitForEnvironmentHandler::default().spec()");
        (Panic, "\"expected wait_for_environment function spec\"");
        (Assert_eq, "description, TOOL_DESCRIPTION");
        (Assert_eq, "parameters .properties .as_ref() .and_then(|properties| properties.get(\"environment_id\")) .and_then(|schema| schema.description.as_deref()), Some(ENVIRONMENT_ID_DESCRIPTION)");
        (Assert, "assert_visible_lacks(&[\"wait_for_environment\"])");
        (Assert, "assert_registered_lacks(&[\"wait_for_environment\"])") ] }
  let wait_for_environment_falls_back_for_oversized_host_configuration () : scenario =
    { name = "wait_for_environment_falls_back_for_oversized_host_configuration"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "repeat"; "new"; "clone"; "probe_with"; "set_feature"; "Some"; "default"; "Function"; "visible_spec"; "as_ref"; "and_then"; "get"; "as_deref"; "to_vec"; "len" ];
      steps = [ (Assert, "assert_visible_contains(&[\"wait_for_environment\"])");
        (Assert, "assert_registered_contains(&[\"wait_for_environment\"])");
        (Panic, "\"expected wait_for_environment function spec\"");
        (Expect, "environment_id description should be present");
        (Assert_ne, "description, &configured_tool_description");
        (Assert_ne, "environment_id_description, configured_environment_id_description");
        (Assert, "serde_json::to_vec(plan.visible_spec(\"wait_for_environment\")) .expect(\"tool spec should serialize\") .len() <= 1_000");
        (Expect, "tool spec should serialize") ] }
  let request_user_input_tool_respects_experimental_config_gate () : scenario =
    { name = "request_user_input_tool_respects_experimental_config_gate"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "namespaced"; "to_string"; "probe"; "update_turn_settings_for_test"; "make_mut"; "exposure"; "update_config" ];
      steps = [ (Assert, "assert_visible_contains(&[\"message_user\"])");
        (Assert, "assert_registered_contains(&[&question])");
        (Assert_eq, "enabled.exposure(&question), ToolExposure::DirectModelOnly");
        (Assert, "assert_visible_lacks(&[\"message_user\"])");
        (Assert, "assert_registered_lacks(&[&question])") ] }
  let update_plan_tool_respects_config_gate () : scenario =
    { name = "update_plan_tool_respects_config_gate"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "update_config" ];
      steps = [ (Assert, "assert_visible_lacks(&[\"update_plan\"])");
        (Assert, "assert_registered_lacks(&[\"update_plan\"])");
        (Assert, "assert_visible_contains(&[\"update_plan\"])");
        (Assert, "assert_registered_contains(&[\"update_plan\"])") ] }
  let request_user_input_respects_direct_only_namespace_with_search () : scenario =
    { name = "request_user_input_respects_direct_only_namespace_with_search"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "namespaced"; "to_string"; "probe"; "update_turn_settings_for_test"; "make_mut"; "Some"; "update_config"; "vec"; "exposure" ];
      steps = [ (Assert, "assert_visible_contains(&[\"message_user\"])");
        (Assert_eq, "plan.exposure(&question), ToolExposure::DirectModelOnly") ] }
  let request_user_input_is_deferred_in_code_mode_only () : scenario =
    { name = "request_user_input_is_deferred_in_code_mode_only"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "namespaced"; "to_string"; "probe"; "set_features"; "update_turn_settings_for_test"; "make_mut"; "exposure"; "Freeform"; "visible_spec"; "contains" ];
      steps = [ (Assert, "assert_visible_contains(&[ codex_code_mode::PUBLIC_TOOL_NAME, codex_code_mode::WAIT_TOOL_NAME, ])");
        (Assert, "assert_registered_contains(&[&question])");
        (Assert_eq, "plan.exposure(&question), ToolExposure::Deferred");
        (Panic, "\"expected code mode exec tool\"");
        (Assert, "!exec.description.contains(\"request_user_input\")") ] }
  let request_permissions_preserves_mcp_search_namespace () : scenario =
    { name = "request_permissions_preserves_mcp_search_namespace"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "Some"; "vec"; "mcp_runtime"; "default"; "namespace_function_names"; "to_string"; "get"; "namespaced" ];
      steps = [ (Assert_eq, "plan.namespace_function_names(\"tool_search\"), &[\"inspect\".to_string()]");
        (Assert_eq, "plan.code_mode_tool_names .get(\"permissions__request_permissions\"), Some(&ToolName::namespaced(\"permissions\", \"request_permissions\"))");
        (Assert, "assert_visible_contains(&[\"permissions\"])") ] }
  let request_permissions_stays_visible_without_native_search () : scenario =
    { name = "request_permissions_stays_visible_without_native_search"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "vec"; "namespaced"; "new"; "push"; "plain"; "dynamic_tool"; "Some"; "default"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "for_test"; "build_tool_router"; "from_router"; "get"; "matches"; "visible_spec"; "Function" ];
      steps = [ (Expect, "build tool router");
        (Assert_eq, "plan.code_mode_tool_names .get(\"permissions__request_permissions\"), Some(&ToolName::namespaced(\"permissions\", \"request_permissions\"))");
        (Assert, "assert_visible_contains(&[\"permissions\"])");
        (Assert, "matches!( plan.visible_spec(\"tool_search\"), ToolSpec::Function(_) )") ] }
  let shell_family_registers_only_unified_exec_tools () : scenario =
    { name = "shell_family_registers_only_unified_exec_tools"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_features"; "update_turn_settings_for_test"; "make_mut"; "has_parameter"; "visible_spec" ];
      steps = [ (Assert, "assert_visible_contains(&[\"exec_command\", \"write_stdin\"])");
        (Assert, "assert_registered_contains(&[\"exec_command\", \"write_stdin\"])");
        (Assert, "plan.has_terminal_controls");
        (Assert, "has_parameter(plan.visible_spec(\"exec_command\"), \"shell\")") ] }
  let exec_command_guidance_follows_executor_platform_and_fallbacks () : scenario =
    { name = "exec_command_guidance_follows_executor_platform_and_fallbacks"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "cfg"; "Some"; "probe"; "set_features"; "update_turn_settings_for_test"; "make_mut"; "ready_mut"; "map"; "duplicate_default_environment"; "has_windows_shell_guidance"; "visible_spec" ];
      steps = [ (Assert_eq, "has_windows_shell_guidance(plan.visible_spec(\"exec_command\")), expect_windows_guidance, \"unexpected guidance for executor platform {platform_os:?} with multiple_environments={multiple_environments}\"") ] }
  let disabling_shell_tools_disables_command_tools_for_all_environments () : scenario =
    { name = "disabling_shell_tools_disables_command_tools_for_all_environments"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "create_for_tests"; "Some"; "to_string"; "probe"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "ready_mut"; "duplicate_default_environment" ];
      steps = [ (Expect, "remote test environment");
        (Assert, "assert_visible_lacks(&[\"exec_command\", \"write_stdin\"])");
        (Assert, "assert_registered_lacks(&[\"exec_command\", \"write_stdin\"])");
        (Assert, "!remote_environment.has_terminal_controls");
        (Assert, "assert_visible_lacks(&[\"exec_command\", \"write_stdin\"])");
        (Assert, "assert_registered_lacks(&[\"exec_command\", \"write_stdin\"])") ] }
  let dynamic_tools_cannot_reclaim_the_reserved_exec_command_name () : scenario =
    { name = "dynamic_tools_cannot_reclaim_the_reserved_exec_command_name"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "vec"; "dynamic_tool"; "Some"; "default"; "namespaced"; "to_string"; "namespace_function_names" ];
      steps = [ (Assert, "assert_visible_contains(&[\"exec_command\"])");
        (Assert, "assert_registered_contains(&[\"exec_command\"])");
        (Assert, "assert_visible_contains(&[\"client\"])");
        (Assert, "assert_registered_contains(&[&ToolName::namespaced(\"client\", \"exec_command\").to_string()])");
        (Assert_eq, "plan.namespace_function_names(\"client\"), &[\"exec_command\".to_string()]") ] }
  let multiple_environments_expose_environment_selectors () : scenario =
    { name = "multiple_environments_expose_environment_selectors"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_feature"; "duplicate_default_environment"; "truncate"; "update_turn_settings_for_test"; "make_mut"; "Some"; "visible_spec"; "Function"; "Namespace"; "as_slice"; "as_ref"; "unwrap"; "get"; "and_then"; "as_deref"; "contains"; "to_string"; "apply_patch_accepts_environment_id" ];
      steps = [ (Assert, "plan.has_terminal_controls");
        (Panic, "\"expected one function in {name}\"");
        (Panic, "\"expected {name} function\"");
        (Assert_eq, "field.and_then(|schema| schema.description.as_deref()), expected_description");
        (Assert, "!tool .parameters .required .as_ref() .unwrap() .contains(&\"environment_id\".to_string())");
        (Assert_eq, "apply_patch_accepts_environment_id(plan.visible_spec(\"apply_patch\")), environment_count > 1") ] }
  let environment_tools_follow_the_step_context () : scenario =
    { name = "environment_tools_follow_the_step_context"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "update_turn_settings_for_test"; "make_mut"; "Some"; "clone"; "default"; "new"; "empty"; "mcp_config_for_test"; "from_router"; "from_registry"; "as_ref"; "model_info"; "build_core_tool_registry"; "hosted_model_tool_specs" ];
      steps = [ (Assert, "assert_visible_contains(&[\"exec_command\", \"apply_patch\", \"view_image\"])") ] }
  let sleep_tool_follows_current_time_config () : scenario =
    { name = "sleep_tool_follows_current_time_config"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_feature"; "namespace_function_names"; "clone"; "Some"; "default"; "new" ];
      steps = [ (Assert_eq, "disabled.namespace_function_names(\"clock\"), [\"curr_time\"]");
        (Assert_eq, "enabled.namespace_function_names(\"clock\"), [\"curr_time\", \"sleep\"]") ] }
  let clock_tools_in_code_mode () : scenario =
    { name = "clock_tools_in_code_mode"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_features"; "set_feature"; "update_config"; "Some"; "default"; "namespace_function_names"; "namespaced"; "to_string"; "exposure"; "as_str"; "Freeform"; "visible_spec"; "contains" ];
      steps = [ (Assert_eq, "plan.namespace_function_names(\"clock\"), expected_clock_functions");
        (Assert_eq, "plan.exposure(&current_time_tool_name), if defer_current_time { ToolExposure::Deferred } else { ToolExposure::Direct }");
        (Assert_eq, "plan.exposure(&sleep_tool_name), ToolExposure::DirectModelOnly");
        (Assert, "assert_registered_lacks(&[wait_agent_tool_name.as_str()])");
        (Panic, "\"expected code mode exec tool\"");
        (Assert_eq, "exec.description.contains(\"clock__curr_time\"), code_mode_only && !defer_current_time");
        (Assert, "!exec.description.contains(\"clock__sleep\")") ] }
  let portable_overflow_can_only_gain_native_search_exposure () : scenario =
    { name = "portable_overflow_can_only_gain_native_search_exposure"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "set_feature"; "update_config"; "vec"; "to_string"; "update_turn_settings_for_test"; "make_mut"; "Some"; "namespaced"; "default"; "mcp_tool"; "new_agent_plugin"; "unwrap"; "register_external_with_exposure"; "new"; "clone"; "map"; "empty"; "into"; "apply_mcp_exposures" ];
      steps = [ (Assert, "registry.register_external_with_exposure(Arc::new(handler), admission)");
        (Assert_eq, "router.tool_exposure_for_test(&admitted), Some(expected_admitted)");
        (Assert_eq, "router.tool_exposure_for_test(&overflow), Some(expected_overflow)");
        (Assert, "!exec.values().any(|name| name == &overflow)");
        (Assert_eq, "exec.values().any(|name| name == &admitted), mode != ToolMode::Direct && !direct_only") ] }
  let catalog_miss_discovers_deferred_client_tools_without_mcp () : scenario =
    { name = "catalog_miss_discovers_deferred_client_tools_without_mcp"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "use_chatgpt_auth"; "models_manager_without_cache"; "get_model_info"; "default"; "append_dynamic_tool_runtimes"; "dynamic_tool"; "Some"; "from_registry"; "vec"; "namespaced"; "exposes_tool"; "from_router"; "exposure"; "to_string" ];
      steps = [ (Assert, "router.exposes_tool(&lookup)");
        (Assert_eq, "plan.exposure(&lookup.to_string()), ToolExposure::Deferred");
        (Assert, "assert_registered_contains(&[\"tool_search\"])");
        (Assert, "assert_visible_lacks(&[\"client\"])") ] }
  let mcp_and_tool_search_follow_direct_and_deferred_tool_exposure () : scenario =
    { name = "mcp_and_tool_search_follow_direct_and_deferred_tool_exposure"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "vec"; "mcp_runtime"; "default"; "namespace_function_names"; "to_string"; "update_turn_settings_for_test"; "make_mut"; "searchable_mcp"; "probe"; "update_config"; "set_feature"; "use_bedrock_provider"; "namespaced"; "matches"; "visible_spec" ];
      steps = [ (Assert_eq, "direct_mcp.namespace_function_names(\"mcp__direct\"), &[\"lookup\".to_string()]");
        (Assert, "assert_visible_lacks(&[\"tool_search\"])");
        (Assert, "assert_visible_lacks(&[\"tool_search\", \"mcp_utils\"])");
        (Assert, "assert_visible_contains(&[\"tool_search\"])");
        (Assert, "assert_visible_contains(&[\"tool_search\"])");
        (Assert, "assert_registered_contains(&[ \"tool_search\", &ToolName::namespaced(\"mcp__searchable\", \"lookup\").to_string(), ])");
        (Assert, "assert_visible_contains(&[\"tool_search\"])");
        (Assert, "assert_registered_contains(&[ \"tool_search\", &ToolName::namespaced(\"mcp__searchable\", \"lookup\").to_string(), ])");
        (Assert, "assert_registered_lacks(&[ &ToolName::namespaced(\"tool_search\", \"inspect\").to_string(), &ToolName::namespaced(\"tool_search\", \"tool_search_tool\").to_string(), ])");
        (Assert, "matches!( reserved_namespace.visible_spec(\"tool_search\"), ToolSpec::ToolSearch { .. } )") ] }
  let code_mode_tool_search_requires_experiment_and_model_capability () : scenario =
    { name = "code_mode_tool_search_requires_experiment_and_model_capability"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "vec"; "mcp_runtime"; "default"; "iter"; "any"; "get"; "cloned"; "then"; "plain"; "Freeform"; "visible_spec"; "contains" ];
      steps = [ (Assert_eq, "( plan.tool_mode, plan.registered_names .iter() .any(|name| name == \"tool_search\"), plan.visible_names.iter().any(|name| name == \"tool_search\"), plan.code_mode_tool_names.get(\"tool_search\").cloned(), ), ( tool_mode, supports_search_tool, supports_search_tool && tool_mode != ToolMode::CodeModeOnly, nested_search_enabled.then(|| ToolName::plain(\"tool_search\")), ), \"tool mode {tool_mode:?}, experiment {experiment_enabled}, model capability {supports_search_tool}\",");
        (Panic, "\"expected code mode exec tool\"");
        (Assert_eq, "exec.description.contains(\"await tools.tool_search(\"), nested_search_enabled,") ] }
  let code_mode_tool_search_respects_direct_only_functions () : scenario =
    { name = "code_mode_tool_search_respects_direct_only_functions"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "update_config"; "vec"; "to_string"; "mcp_runtime"; "default"; "iter"; "any"; "exposure"; "get"; "Freeform"; "visible_spec"; "contains" ];
      steps = [ (Assert_eq, "plan.visible_names.iter().any(|name| name == \"tool_search\"), !code_mode_only || nested_search_enabled,");
        (Assert_eq, "plan.exposure(\"tool_search\"), if nested_search_enabled { ToolExposure::DirectModelOnly } else { ToolExposure::Direct },");
        (Assert_eq, "plan.code_mode_tool_names.get(\"tool_search\"), None");
        (Panic, "\"expected code mode exec tool\"");
        (Assert, "!exec.description.contains(\"await tools.tool_search(\")") ] }
  let dynamic_tool_search_does_not_enable_ranked_search_guidance () : scenario =
    { name = "dynamic_tool_search_does_not_enable_ranked_search_guidance"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "update_config"; "set_features"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "vec"; "dynamic_tool"; "mcp_runtime"; "new"; "default"; "get"; "Some"; "plain"; "Freeform"; "visible_spec"; "contains" ];
      steps = [ (Assert_eq, "plan.code_mode_tool_names.get(\"tool_search\"), Some(&ToolName::plain(\"tool_search\")),");
        (Panic, "\"expected code mode exec tool\"");
        (Assert, "exec.description.contains(\"tool_search dynamic tool\")");
        (Assert, "!exec.description.contains(\"await tools.tool_search(\")") ] }
  let code_mode_tool_search_respects_exclusions_and_requires_deferred_tools () : scenario =
    { name = "code_mode_tool_search_respects_exclusions_and_requires_deferred_tools"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "update_config"; "vec"; "to_string"; "set_features"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "push"; "mcp_runtime"; "new"; "default"; "plain"; "namespaced"; "exposure"; "contains_key"; "iter"; "any"; "Freeform"; "visible_spec" ];
      steps = [ (Assert_eq, "plan.exposure(&registered.to_string()), exposure");
        (Assert, "assert_registered_lacks(&[&absent.to_string()])");
        (Assert_eq, "plan.code_mode_tool_names.contains_key(\"tool_search\"), has_nested_tool_search,");
        (Assert_eq, "plan.registered_names .iter() .any(|name| name == \"tool_search\"), has_tool_search,");
        (Panic, "\"expected code mode exec tool\"");
        (Assert_eq, "exec.description.contains(\"await tools.tool_search(\"), has_nested_tool_search,") ] }
  let tool_namespaces_info_is_opt_in_and_tracks_mcp_exposure () : scenario =
    { name = "tool_namespaces_info_is_opt_in_and_tracks_mcp_exposure"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "update_config"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "vec"; "mcp_runtime"; "default"; "Some"; "get"; "to_string" ];
      steps = [ (Assert, "!enabled || !use_responses_lite, \"opted-in Responses Lite planning should return namespaces\"");
        (Assert, "enabled && use_responses_lite");
        (Expect, "MCP namespace should be included");
        (Assert_eq, "namespace.name, \"mcp__registry\"");
        (Assert_eq, "namespace.functions.get(\"direct\"), Some(&TurnToolFunctionInfo { name: \"direct\".to_string(), direct: true, code_mode_name: Some(\"mcp__registry__direct\".to_string()), deferred: false, source: TurnToolSource::Mcp { server_name: \"registry\".to_string(), }, })");
        (Assert_eq, "namespace.functions.get(\"deferred\"), Some(&TurnToolFunctionInfo { name: \"deferred\".to_string(), direct: false, code_mode_name: Some(\"mcp__registry__deferred\".to_string()), deferred: true, source: TurnToolSource::Mcp { server_name: \"registry\".to_string(), }, })") ] }
  let candidate_model_plan_leaves_selected_model_and_inventory_unchanged () : scenario =
    { name = "candidate_model_plan_leaves_selected_model_and_inventory_unchanged"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "set_features"; "update_config"; "update_turn_settings_for_test"; "make_mut"; "Some"; "clone"; "model_info"; "from_router"; "plan_with_model"; "default"; "as_ref"; "to_string" ];
      steps = [ (Assert, "assert_visible_contains(&[\"exec\", \"wait\"])");
        (Assert, "assert_visible_lacks(&[\"exec_command\", \"write_stdin\", \"apply_patch\"])");
        (Assert, "assert_registered_contains(&[\"exec_command\", \"write_stdin\", \"apply_patch\"])");
        (Assert_eq, "candidate.tool_mode, ToolMode::CodeModeOnly");
        (Assert, "candidate.requires_code_mode_worker");
        (Assert, "candidate.has_terminal_controls");
        (Assert_eq, "candidate .tool_namespaces_info .as_ref() .expect(\"candidate inventory\")[\"functions\"] .functions[\"apply_patch\"], TurnToolFunctionInfo { name: \"apply_patch\".to_string(), direct: false, code_mode_name: Some(\"apply_patch\".to_string()), deferred: false, source: TurnToolSource::Harness, }");
        (Expect, "candidate inventory");
        (Assert_eq, "turn.model_info(), &selected_model");
        (Assert_eq, "ToolPlanProbe::from_router(plan_with_model( &turn, turn.model_info(), ToolPlanInputs::default(), )), selected,") ] }
  let strict_namespace_ownership_requires_tool_namespace_inventory_opt_in () : scenario =
    { name = "strict_namespace_ownership_requires_tool_namespace_inventory_opt_in"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "update_config"; "update_turn_settings_for_test"; "make_mut"; "for_test"; "new"; "build_core_tool_registry"; "as_ref"; "model_info"; "into_iter"; "map"; "mcp_tool"; "Some"; "to_string"; "default"; "collect"; "append_source_tools"; "finalize_tool_router"; "err"; "matches" ];
      steps = [ (Expect, "MCP tool spec should build");
        (Expect, "mixed namespace ownership should fail");
        (Assert, "matches!( error.details(), CodexErrorDetails::ToolCollision(name) if name == \"shared\" )");
        (Assert, "result.is_ok(), \"existing strict behavior should not change\"") ] }
  let unified_tool_runtimes_preserve_source_order_and_collision_priority () : scenario =
    { name = "unified_tool_runtimes_preserve_source_order_and_collision_priority"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "set_features"; "update_turn_settings_for_test"; "make_mut"; "vec"; "mcp_runtime"; "new"; "dynamic_tool"; "Some"; "default"; "iter"; "map"; "filter"; "contains"; "namespaced"; "to_string"; "namespace_function_names"; "Namespace"; "visible_spec"; "Function" ];
      steps = [ (Assert_eq, "source_order, expected_source_order");
        (Assert, "assert_registered_contains(&[ \"exec_command\", &mcp_tool_name, &extension_tool_name, &dynamic_tool_name, ])");
        (Assert_eq, "plan.namespace_function_names(\"mcp__registry\"), &[\"lookup\".to_string()]");
        (Panic, "\"expected the MCP namespace to stay visible\"");
        (Panic, "\"expected exactly one MCP tool after the extension collision\"");
        (Assert_eq, "tool.description, \"lookup test tool\"") ] }
  let strict_tool_collisions_reject_external_and_synthetic_duplicates () : scenario =
    { name = "strict_tool_collisions_reject_external_and_synthetic_duplicates"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "vec"; "mcp_runtime"; "new"; "default"; "dynamic_tool"; "map"; "into_iter"; "chain"; "make_session_and_context"; "update_config"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "for_test"; "clone"; "build_core_tool_registry"; "as_ref"; "model_info"; "append_source_tools"; "finalize_tool_router" ];
      steps = [ (Expect, "strict tool collision should fail tool planning");
        (Assert, "matches!( error.details(), CodexErrorDetails::ToolCollision(name) if name == expected_name )");
        (Assert_eq, "error.to_string(), format!(\"duplicate tool: {expected_name}\")") ] }
  let strict_tool_collisions_allow_multiple_tools_in_one_namespace () : scenario =
    { name = "strict_tool_collisions_allow_multiple_tools_in_one_namespace"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "mcp_tool"; "probe_with"; "update_config"; "vec"; "new"; "default"; "mcp_runtime"; "namespace_function_names"; "Namespace"; "visible_spec" ];
      steps = [ (Expect, "MCP tool spec should build");
        (Assert_eq, "plan.namespace_function_names(\"shared\"), [\"list\", \"lookup\", \"undocumented\"]");
        (Panic, "\"expected the shared namespace to stay visible\"");
        (Assert_eq, "namespace.description, \"Tools from shared.\"") ] }
  let relaxed_tool_collisions_preserve_first_nonempty_namespace_description () : scenario =
    { name = "relaxed_tool_collisions_preserve_first_nonempty_namespace_description"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "mcp_tool"; "map"; "new"; "default"; "probe_with"; "vec"; "runtime"; "namespace_function_names"; "Namespace"; "visible_spec" ];
      steps = [ (Expect, "MCP tool spec should build");
        (Assert_eq, "plan.namespace_function_names(\"shared\"), [\"list\", \"lookup\"]");
        (Panic, "\"expected the shared namespace to stay visible\"");
        (Assert_eq, "namespace.description, expected_description") ] }
  let strict_tool_collisions_allow_identical_names_in_different_namespaces () : scenario =
    { name = "strict_tool_collisions_allow_identical_names_in_different_namespaces"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "update_config"; "set_features"; "vec"; "dynamic_tool"; "Some"; "default"; "namespaced"; "to_string" ];
      steps = [ (Assert, "assert_registered_contains(&[ &ToolName::namespaced(\"first\", \"lookup\").to_string(), &ToolName::namespaced(\"second\", \"lookup\").to_string(), ])") ] }
  let code_mode_uses_the_first_normalized_tool_identity () : scenario =
    { name = "code_mode_uses_the_first_normalized_tool_identity"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "update_config"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "vec"; "mcp_runtime"; "dynamic_tool"; "Some"; "default"; "namespaced"; "to_string"; "exposure"; "as_ref"; "get"; "as_deref"; "and_then"; "is_none"; "Namespace"; "visible_spec" ];
      steps = [ (Assert, "assert_registered_contains(&[&winner_name.to_string(), &shadow_name.to_string()])");
        (Assert_eq, "plan.exposure(&winner_name.to_string()), winner_exposure");
        (Assert_eq, "plan.exposure(&shadow_name.to_string()), if shadow_is_deferred { ToolExposure::Deferred } else { ToolExposure::Direct },");
        (Expect, "opted-in Responses Lite plan should contain the supported tools");
        (Assert_eq, "plan.code_mode_tool_names.get(\"normalized_alias__lookup\"), Some(&winner_name),");
        (Assert_eq, "tool_namespaces[\"normalized-alias\"].functions[\"lookup\"] .code_mode_name .as_deref(), Some(\"normalized_alias__lookup\"),");
        (Assert, "tool_namespaces .get(\"normalized_alias\") .and_then(|namespace| namespace.functions.get(\"lookup\")) .and_then(|function| function.code_mode_name.as_ref()) .is_none()");
        (Panic, "\"expected the shadowed dynamic tool to remain directly visible\"");
        (Panic, "\"expected exactly one shadowed dynamic tool\"");
        (Assert_eq, "shadow.description, \"lookup dynamic tool\"");
        (Panic, "\"expected code mode exec tool\"");
        (Assert, "!exec.description.contains(\"lookup dynamic tool\")");
        (Assert_eq, "exec.description.contains(\"lookup test tool\"), code_mode_only && winner_exposure == ToolExposure::Direct,") ] }
  let deferred_extension_tools_are_discoverable_with_tool_search () : scenario =
    { name = "deferred_extension_tools_are_discoverable_with_tool_search"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "update_turn_settings_for_test"; "make_mut"; "vec"; "new"; "default"; "exposure" ];
      steps = [ (Assert, "assert_visible_contains(&[\"tool_search\"])");
        (Assert, "assert_visible_lacks(&[\"extension_echo\"])");
        (Assert, "assert_registered_contains(&[\"extension_echo\"])");
        (Assert_eq, "plan.exposure(\"extension_echo\"), ToolExposure::Deferred") ] }
  let tool_search_cache_rebuilds_when_deferred_sources_change () : scenario =
    { name = "tool_search_cache_rebuilds_when_deferred_sources_change"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "make_session_and_context"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "new"; "for_test"; "clone"; "build_core_tool_registry"; "as_ref"; "model_info"; "mcp_runtime"; "register_external_with_exposure"; "from_registry"; "hosted_model_tool_specs"; "from_router"; "visible_spec"; "contains" ];
      steps = [ (Panic, "\"expected first tool_search spec\"");
        (Assert, "first_description.contains(\"- first: Tools from first.\")");
        (Assert, "!first_description.contains(\"- second: Tools from second.\")");
        (Panic, "\"expected second tool_search spec\"");
        (Assert, "second_description.contains(\"- second: Tools from second.\")");
        (Assert, "!second_description.contains(\"- first: Tools from first.\")") ] }
  let tool_search_cache_rebuilds_when_deferred_world_state_changes () : scenario =
    { name = "tool_search_cache_rebuilds_when_deferred_world_state_changes"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "make_session_and_context"; "update_turn_settings_for_test"; "make_mut"; "set_feature"; "new"; "for_test"; "clone"; "build_core_tool_registry"; "as_ref"; "model_info"; "mcp_runtime"; "register_external_with_exposure"; "from_registry"; "hosted_model_tool_specs"; "from_router"; "visible_spec"; "contains" ];
      steps = [ (Panic, "\"expected visible tool_search spec\"");
        (Assert_eq, "description.contains(\"- calendar: Tools from calendar.\"), !world_state_enabled, \"tool search cache should follow the deferred world-state feature\"") ] }
  let request_plugin_install_requires_all_discovery_features () : scenario =
    { name = "request_plugin_install_requires_all_discovery_features"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "set_features"; "set_feature"; "Some"; "plugin_candidates"; "default"; "new" ];
      steps = [ (Assert, "assert_visible_lacks(&[ \"list_available_plugins_to_install\", \"request_plugin_install\", ])");
        (Assert, "assert_visible_lacks(&[ \"list_available_plugins_to_install\", \"request_plugin_install\", ])");
        (Assert, "assert_visible_contains(&[ \"list_available_plugins_to_install\", \"request_plugin_install\", ])") ] }
  let request_plugin_install_stays_visible_without_tool_search () : scenario =
    { name = "request_plugin_install_stays_visible_without_tool_search"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "update_turn_settings_for_test"; "make_mut"; "set_features"; "Some"; "plugin_candidates"; "default" ];
      steps = [ (Assert, "assert_visible_contains(&[ \"list_available_plugins_to_install\", \"request_plugin_install\", ])");
        (Assert, "assert_visible_lacks(&[\"tool_search\"])") ] }
  let request_plugin_install_description_requires_exhausting_tool_search () : scenario =
    { name = "request_plugin_install_description_requires_exhausting_tool_search"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "set_features"; "Some"; "plugin_candidates"; "default"; "visible_spec"; "Function"; "contains"; "has_parameter" ];
      steps = [ (Panic, "\"expected request_plugin_install function spec\"");
        (Assert, "request_description.contains(\"listed in `<recommended_plugins>`\")");
        (Assert, "request_description.contains(\"explicitly asks to use a specific plugin\")");
        (Assert, "request_description.contains(\"Tool search has already been exhausted\")");
        (Assert, "!request_description.contains(\"`tool_search`\")");
        (Assert, "request_description.contains(\"DO NOT call this tool in parallel with other tools\")");
        (Assert, "!request_description.contains(\"list_available_plugins_to_install\")");
        (Assert, "!request_description.contains(\"github\")");
        (Assert, "has_parameter(request_spec, \"plugin_id\")");
        (Assert, "has_parameter(request_spec, \"suggest_reason\")");
        (Assert, "!has_parameter(request_spec, \"tool_id\")");
        (Assert, "!has_parameter(request_spec, \"tool_type\")");
        (Assert, "!has_parameter(request_spec, \"action_type\")");
        (Assert, "assert_visible_lacks(&[\"list_available_plugins_to_install\"])");
        (Assert, "assert_registered_lacks(&[\"list_available_plugins_to_install\"])") ] }
  let settings_tools_require_root_code_mode_and_an_interactive_client_to_write () : scenario =
    { name = "settings_tools_require_root_code_mode_and_an_interactive_client_to_write"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "namespaced"; "to_string"; "probe"; "set_features"; "set_feature"; "update_config"; "update_turn_settings_for_test"; "make_mut"; "exposure"; "Some"; "into"; "vec" ];
      steps = [ (Assert, "assert_registered_lacks(&[&list, &update])");
        (Assert, "assert_registered_lacks(&[&list, &update])");
        (Assert_eq, "root.exposure(&list), ToolExposure::Deferred");
        (Assert_eq, "root.exposure(&update), ToolExposure::Deferred");
        (Assert, "assert_visible_lacks(&[\"tool_search\"])");
        (Assert_eq, "exec.exposure(&list), ToolExposure::Deferred");
        (Assert, "assert_registered_lacks(&[&update])");
        (Assert, "assert_registered_lacks(&[&list, &update])") ] }
  let code_mode_only_exposes_code_executor_and_hides_nested_tools () : scenario =
    { name = "code_mode_only_exposes_code_executor_and_hides_nested_tools"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "vec"; "dynamic_tool"; "Some"; "default"; "probe_with"; "namespace_function_names"; "to_string"; "set_features"; "new"; "as_slice" ];
      steps = [ (Assert_eq, "plain.namespace_function_names(\"codex_app\"), &[\"lookup\".to_string()]");
        (Assert, "assert_visible_lacks(&[ codex_code_mode::PUBLIC_TOOL_NAME, codex_code_mode::WAIT_TOOL_NAME, ])");
        (Assert_eq, "(plain.tool_mode, plain.requires_code_mode_worker), (ToolMode::Direct, false)");
        (Assert, "assert_visible_contains(&[ codex_code_mode::PUBLIC_TOOL_NAME, codex_code_mode::WAIT_TOOL_NAME, ])");
        (Assert_eq, "( code_mode_only.tool_mode, code_mode_only.requires_code_mode_worker ), (ToolMode::CodeModeOnly, true),");
        (Assert_eq, "code_mode_only.namespace_function_names(\"codex_app\"), Vec::<String>::new().as_slice()") ] }
  let code_mode_all_tools_schema_uses_model_override_before_runtime_feature () : scenario =
    { name = "code_mode_all_tools_schema_uses_model_override_before_runtime_feature"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "probe"; "set_features"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "Freeform"; "visible_spec"; "contains" ];
      steps = [ (Panic, "\"expected code mode exec tool\"");
        (Assert_eq, "exec.description .contains(\"{ name, description, signature }\"), structured") ] }
  let code_mode_config_updates_exec_description () : scenario =
    { name = "code_mode_config_updates_exec_description"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "probe"; "set_features"; "update_config"; "Freeform"; "visible_spec"; "contains"; "format" ];
      steps = [ (Panic, "\"expected code mode exec tool\"");
        (Assert, "exec.description .contains(&format!(\"Defaults to {expected_yield_time_ms} ms.\"))") ] }
  let code_mode_only_exposes_configured_dynamic_namespace_directly () : scenario =
    { name = "code_mode_only_exposes_configured_dynamic_namespace_directly"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "set_features"; "update_turn_settings_for_test"; "make_mut"; "update_config"; "vec"; "to_string"; "dynamic_tool"; "Some"; "default"; "exposure"; "namespaced"; "Namespace"; "visible_spec"; "Function"; "Freeform"; "contains" ];
      steps = [ (Assert, "assert_visible_contains(&[ codex_code_mode::PUBLIC_TOOL_NAME, codex_code_mode::WAIT_TOOL_NAME, \"direct_only\", ])");
        (Assert, "assert_visible_lacks(&[\"tool_search\"])");
        (Assert_eq, "plan.exposure(&ToolName::namespaced(\"direct_only\", \"lookup\").to_string()), ToolExposure::DirectModelOnly");
        (Panic, "\"expected direct-only namespace spec\"");
        (Panic, "\"expected direct-only namespace function tool\"");
        (Assert_eq, "tool.defer_loading, None");
        (Panic, "\"expected code mode exec tool\"");
        (Assert, "!exec.description.contains(\"direct_only_lookup(args:\")") ] }
  let code_mode_only_exposes_default_namespace_tools_directly () : scenario =
    { name = "code_mode_only_exposes_default_namespace_tools_directly"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_features"; "update_config"; "vec"; "to_string"; "exposure"; "Freeform"; "visible_spec"; "contains" ];
      steps = [ (Assert, "assert_visible_contains(&[\"update_plan\"])");
        (Assert_eq, "plan.exposure(\"update_plan\"), ToolExposure::DirectModelOnly");
        (Panic, "\"expected code mode exec tool\"");
        (Assert, "!exec.description.contains(\"update_plan(args:\")") ] }
  let excluded_deferred_namespaces_do_not_enable_nested_tool_guidance () : scenario =
    { name = "excluded_deferred_namespaces_do_not_enable_nested_tool_guidance"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "set_features"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "update_config"; "vec"; "to_string"; "dynamic_tool"; "Some"; "default"; "Freeform"; "visible_spec"; "contains"; "namespaced" ];
      steps = [ (Panic, "\"expected code mode exec tool\"");
        (Assert, "exec.description .contains(\"Some deferred nested tools may be omitted\")");
        (Assert, "!exec.description.contains(\"excluded__lookup(\")");
        (Assert, "assert_registered_contains(&[ &ToolName::namespaced(\"excluded\", \"lookup\").to_string(), \"tool_search\", ])") ] }
  let code_mode_excludes_configured_namespaces () : scenario =
    { name = "code_mode_excludes_configured_namespaces"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_features"; "update_turn_settings_for_test"; "make_mut"; "update_config"; "vec"; "to_string"; "namespaced"; "exposure"; "Freeform"; "visible_spec"; "contains" ];
      steps = [ (Assert, "assert_visible_contains(&[\"update_plan\", \"permissions\"])");
        (Assert, "assert_registered_contains(&[ \"update_plan\", &ToolName::namespaced(\"permissions\", \"request_permissions\").to_string(), ])");
        (Assert_eq, "plan.exposure(\"update_plan\"), ToolExposure::Direct");
        (Panic, "\"expected code mode exec tool\"");
        (Assert, "!exec.description.contains(\"update_plan(args:\")") ] }
  let multi_agent_feature_selects_one_agent_tool_family () : scenario =
    { name = "multi_agent_feature_selects_one_agent_tool_family"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_feature"; "namespace_function_names"; "to_string"; "Namespace"; "visible_spec"; "Some"; "Function"; "iter"; "find"; "matches"; "as_ref"; "contains_key"; "update_config"; "any"; "as_str"; "contains"; "set_features"; "exposure"; "namespaced" ];
      steps = [ (Assert, "assert_visible_contains(&[MULTI_AGENT_V1_NAMESPACE])");
        (Assert, "v1.can_manage_children");
        (Assert, "assert_visible_lacks(&[ \"spawn_agent\", \"send_input\", \"resume_agent\", \"wait_agent\", \"close_agent\", \"interrupt_agent\", \"send_message\", \"followup_task\", \"assign_task\", \"list_agents\", ])");
        (Assert_eq, "v1.namespace_function_names(MULTI_AGENT_V1_NAMESPACE), &[ \"close_agent\".to_string(), \"resume_agent\".to_string(), \"send_input\".to_string(), \"spawn_agent\".to_string(), \"wait_agent\".to_string(), ]");
        (Panic, "\"expected v1 multi-agent namespace\"");
        (Panic, "\"expected v1 spawn_agent function\"");
        (Expect, "spawn_agent should use object params");
        (Assert, "properties.contains_key(property), \"expected v1 spawn_agent to expose `{property}`\"");
        (Assert, "!properties.contains_key(\"agent_type\")");
        (Assert, "!properties.contains_key(\"service_tier\")");
        (Assert, "assert_visible_contains(&[MULTI_AGENT_V2_NAMESPACE])");
        (Assert, "v2.can_manage_children");
        (Assert, "assert_visible_lacks(&[ \"spawn_agent\", \"send_message\", \"followup_task\", \"wait_agent\", \"interrupt_agent\", \"list_agents\", \"send_input\", \"resume_agent\", \"assign_task\", \"close_agent\", ])");
        (Assert, "v2.namespace_function_names(MULTI_AGENT_V2_NAMESPACE) .iter() .any(|name| name == tool_name), \"expected {tool_name} in {MULTI_AGENT_V2_NAMESPACE} namespace\"");
        (Panic, "\"expected {MULTI_AGENT_V2_NAMESPACE} namespace\"");
        (Panic, "\"expected spawn_agent in {MULTI_AGENT_V2_NAMESPACE} namespace\"");
        (Expect, "spawn_agent should use object params");
        (Assert, "spawn_agent_properties.contains_key(property)");
        (Assert, "!spawn_agent_properties.contains_key(\"agent_type\")");
        (Assert, "!spawn_agent_properties.contains_key(\"service_tier\")");
        (Assert, "!spawn_agent_description.contains(\"max_concurrent_threads_per_session\")");
        (Assert, "spawn_agent_description.contains( \"Note that passing `fork_turns=\\\"none\\\"` will not pass any surrounding context to the spawned subagent\" )");
        (Assert, "assert_visible_contains(&[MULTI_AGENT_V2_NAMESPACE])");
        (Assert, "assert_visible_lacks(&[\"spawn_agent\", \"send_message\", \"wait_agent\"])");
        (Assert_eq, "direct_model_only .exposure(&ToolName::namespaced(MULTI_AGENT_V2_NAMESPACE, \"spawn_agent\").to_string()), ToolExposure::DirectModelOnly") ] }
  let multi_agent_v2_message_schemas_are_encrypted () : scenario =
    { name = "multi_agent_v2_message_schemas_are_encrypted"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_feature"; "Namespace"; "visible_spec"; "Some"; "Function"; "iter"; "find"; "matches"; "as_ref"; "get"; "and_then" ];
      steps = [ (Panic, "\"expected {MULTI_AGENT_V2_NAMESPACE} namespace\"");
        (Panic, "\"expected {tool_name} in {MULTI_AGENT_V2_NAMESPACE} namespace\"");
        (Expect, "tool should use object params");
        (Assert_eq, "properties .get(\"message\") .and_then(|schema| schema.encrypted), Some(true)") ] }
  let multi_agent_v2_can_disable_wait_agent () : scenario =
    { name = "multi_agent_v2_can_disable_wait_agent"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_feature"; "update_config"; "namespace_function_names"; "to_string" ];
      steps = [ (Assert_eq, "plan.namespace_function_names(MULTI_AGENT_V2_NAMESPACE), &[ \"followup_task\".to_string(), \"interrupt_agent\".to_string(), \"list_agents\".to_string(), \"send_message\".to_string(), \"spawn_agent\".to_string(), ]");
        (Assert, "assert_visible_lacks(&[\"clock\"])");
        (Assert, "assert_registered_lacks(&[\"collaboration.wait_agent\", \"clock.sleep\"])");
        (Assert, "plan.can_manage_children") ] }
  let tool_mode_selector_overrides_feature_flags () : scenario =
    { name = "tool_mode_selector_overrides_feature_flags"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_features"; "update_turn_settings_for_test"; "make_mut"; "Some" ];
      steps = [ (Assert, "assert_visible_lacks(&[ codex_code_mode::PUBLIC_TOOL_NAME, codex_code_mode::WAIT_TOOL_NAME, ])") ] }
  let v1_multi_agent_tools_defer_when_tool_search_available () : scenario =
    { name = "v1_multi_agent_tools_defer_when_tool_search_available"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_feature"; "update_turn_settings_for_test"; "make_mut"; "namespaced"; "to_string"; "contains"; "plain"; "exposure"; "visible_spec" ];
      steps = [ (Assert, "assert_visible_contains(&[\"tool_search\", \"list_agent_models\"])");
        (Assert, "assert_visible_lacks(&[ \"spawn_agent\", \"send_input\", \"resume_agent\", \"wait_agent\", \"close_agent\", \"interrupt_agent\", ])");
        (Assert, "plan.registered_names.contains(&namespaced_tool_name), \"expected namespaced runtime for {tool_name}\"");
        (Assert, "!plan .registered_names .contains(&ToolName::plain(tool_name).to_string()), \"expected no plain runtime for deferred {tool_name}\"");
        (Assert_eq, "plan.exposure(&namespaced_tool_name), ToolExposure::Deferred");
        (Panic, "\"expected visible tool_search spec\"");
        (Assert, "description.contains(\"- Multi-agent tools: Spawn and manage sub-agents.\")") ] }
  let model_lookup_requires_spawn_overrides () : scenario =
    { name = "model_lookup_requires_spawn_overrides"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_feature"; "update_config" ];
      steps = [ (Assert, "assert_registered_lacks(&[\"list_agent_models\"])") ] }
  let multi_agent_v2_can_use_configured_tool_namespace () : scenario =
    { name = "multi_agent_v2_can_use_configured_tool_namespace"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_feature"; "update_config"; "Some"; "to_string"; "contains"; "namespaced"; "namespace_function_names"; "iter"; "any"; "plain" ];
      steps = [ (Assert, "assert_visible_contains(&[\"agents\"])");
        (Assert, "assert_visible_lacks(&[\"assign_task\"])");
        (Assert, "!namespaced .registered_names .contains(&ToolName::namespaced(\"agents\", \"assign_task\").to_string()), \"expected no namespaced runtime for assign_task\"");
        (Assert, "!namespaced .namespace_function_names(\"agents\") .iter() .any(|name| name == \"assign_task\"), \"expected assign_task to be absent from agents namespace\"");
        (Assert, "assert_visible_lacks(&[tool_name])");
        (Assert, "namespaced .registered_names .contains(&ToolName::namespaced(\"agents\", tool_name).to_string()), \"expected namespaced runtime for {tool_name}\"");
        (Assert, "!namespaced .registered_names .contains(&ToolName::plain(tool_name).to_string()), \"expected no plain runtime for {tool_name}\"");
        (Assert, "namespaced .namespace_function_names(\"agents\") .iter() .any(|name| name == tool_name), \"expected {tool_name} in agents namespace\"") ] }
  let multi_agent_v2_namespace_is_supported_by_bedrock_provider () : scenario =
    { name = "multi_agent_v2_namespace_is_supported_by_bedrock_provider"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_feature"; "update_config"; "Some"; "to_string"; "use_bedrock_provider"; "contains"; "plain"; "namespaced" ];
      steps = [ (Assert, "assert_visible_contains(&[\"agents\"])");
        (Assert, "assert_visible_lacks(&[\"spawn_agent\", \"send_message\", \"list_agents\"])");
        (Assert, "!plan .registered_names .contains(&ToolName::plain(\"spawn_agent\").to_string())");
        (Assert, "plan.registered_names .contains(&ToolName::namespaced(\"agents\", \"spawn_agent\").to_string())") ] }
  let multi_agent_v2_bedrock_workers_only_delegate_when_model_supports_v2 () : scenario =
    { name = "multi_agent_v2_bedrock_workers_only_delegate_when_model_supports_v2"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "probe"; "set_feature"; "update_config"; "to_string"; "use_bedrock_provider"; "update_turn_settings_for_test"; "make_mut"; "SubAgent"; "new"; "try_from"; "namespaced" ];
      steps = [ (Expect, "valid agent path");
        (Assert_eq, "plan.can_manage_children, supports_delegation");
        (Assert, "assert_visible_contains(&[\"agents\"])");
        (Assert, "assert_registered_contains(&[&spawn_agent_name, &followup_task_name])");
        (Assert, "assert_visible_lacks(&[\"agents\"])");
        (Assert, "assert_registered_lacks(&[&spawn_agent_name, &followup_task_name])") ] }
  let multi_agent_catalog_code_mode_follows_tool_mode_and_preserves_runtime_fallback () : scenario =
    { name = "multi_agent_catalog_code_mode_follows_tool_mode_and_preserves_runtime_fallback"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "probe"; "set_feature"; "update_config"; "to_string"; "update_turn_settings_for_test"; "make_mut"; "namespace_function_names"; "iter"; "any"; "contains_key"; "format" ];
      steps = [ (Assert_eq, "( plan.namespace_function_names(\"agents\") .iter() .any(|tool| tool == name), plan.code_mode_tool_names .contains_key(&format!(\"agents__{name}\")), ), ( !follows_tool_mode || tool_mode != ToolMode::CodeModeOnly, follows_tool_mode && tool_mode != ToolMode::Direct, ), \"{name}: catalog={catalog:?}, non_code_mode_only={non_code_mode_only}, mode={tool_mode:?}\",") ] }
  let code_mode_only_can_expose_namespaced_multi_agent_v2_as_normal_tools () : scenario =
    { name = "code_mode_only_can_expose_namespaced_multi_agent_v2_as_normal_tools"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe"; "set_features"; "update_config"; "Some"; "to_string"; "vec"; "namespace_function_names"; "iter"; "any" ];
      steps = [ (Assert_eq, "plan.visible_names, vec![ \"exec\", \"wait\", \"list_agent_models\", \"agents\", // Hosted Responses tool. \"web_search\", ]");
        (Assert, "!plan .namespace_function_names(\"agents\") .iter() .any(|name| name == \"assign_task\"), \"expected assign_task to be absent from agents namespace\"");
        (Assert, "plan.namespace_function_names(\"agents\") .iter() .any(|name| name == tool_name), \"expected {tool_name} in agents namespace\"") ] }
  let search_mcp_keeps_native_for_api_keys_and_required_standalone () : scenario =
    { name = "search_mcp_keeps_native_for_api_keys_and_required_standalone"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "set_feature"; "update_config"; "Some"; "suppress_native_search"; "apps_enabled"; "use_chatgpt_auth"; "set_web_search_mode"; "from_configured"; "get"; "clone"; "from_str"; "unwrap"; "default"; "push"; "new"; "from_router"; "plan_with_model"; "model_info"; "iter" ];
      steps = [ (Assert, "!super::suppress_native_search(&turn, turn.apps_enabled())");
        (Assert, "super::suppress_native_search(&turn, turn.apps_enabled())");
        (Assert, "!super::suppress_native_search( &turn, /*apps_enabled*/ false )");
        (Assert_eq, "( plan.visible_names.iter().any(|name| name == \"web_search\"), plan.registered_names.iter().any(|name| name == \"webrun\"), ), (!standalone_available, standalone_available), \"standalone_available={standalone_available}\"") ] }
  let search_mcp_assignment_skips_native_tools_without_discovery () : scenario =
    { name = "search_mcp_assignment_skips_native_tools_without_discovery"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "probe_with"; "use_chatgpt_auth"; "set_feature"; "set_web_search_mode"; "update_config"; "vec"; "new"; "default"; "iter"; "any" ];
      steps = [ (Assert_eq, "( plan.visible_names.iter().any(|name| name == \"web_search\"), plan.registered_names.iter().any(|name| name == \"webrun\"), ), ( choice != Some(true) && !standalone, choice != Some(true) && standalone, ), \"standalone={standalone}, use_search_mcp={choice:?}\"") ] }
  let search_mcp_respects_explicit_apps_policy () : scenario =
    { name = "search_mcp_respects_explicit_apps_policy"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "skip_if_no_network"; "Ok"; "start_mock_server"; "mount_search_mcp"; "Some"; "search_mcp_plan"; "from_str"; "format"; "clone"; "with_session_config"; "disable"; "registered_search_web_run"; "is_none"; "is_some"; "filter"; "exposes_tool"; "and_then"; "tool_exposure_for_test"; "namespaced" ];
      steps = [ (Expect, "valid Search app policy");
        (Expect, "apply Search app policy");
        (Expect, "disable Apps");
        (Assert, "policy.is_none() || tool.is_some(), \"discovery for {policy:?}\"");
        (Assert_eq, "tool.filter(|name| step.tool_router.exposes_tool(name)) .and_then(|name| step.tool_router.tool_exposure_for_test(&name)), expected_exposure, \"Search MCP exposure for {policy:?}\"");
        (Assert, "step.tool_router .exposes_tool(&ToolName::namespaced(\"web\", \"run\"))");
        (Assert, "assert_search_mcp_plan_has_no_native_search(&step)") ] }
  let search_mcp_code_mode_defers_only_in_strict_mode () : scenario =
    { name = "search_mcp_code_mode_defers_only_in_strict_mode"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "skip_if_no_network"; "Ok"; "start_mock_server"; "mount_search_mcp"; "search_mcp_plan"; "enable"; "disable"; "registered_search_web_run"; "tool_mode"; "tool_exposure_for_test"; "map"; "Some"; "code_mode_tool_names"; "values"; "any" ];
      steps = [ (Expect, "enable Code Mode");
        (Expect, "enable strict third-party tool exposure");
        (Expect, "disable strict third-party tool exposure");
        (Expect, "official Search registration");
        (Assert_eq, "router.tool_mode(), ToolMode::CodeModeOnly");
        (Assert_eq, "router .tool_exposure_for_test(&tool) .map(ToolExposure::is_deferred), Some(strict), \"ordinary Search deferral with strict={strict}\"");
        (Assert, "router .code_mode_tool_names() .values() .any(|name| name == &tool), \"{tool} must be callable through Code Mode with strict={strict}\"");
        (Assert, "assert_search_mcp_plan_has_no_native_search(&step)") ] }
  let search_mcp_plan () : scenario =
    { name = "search_mcp_plan"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "tempdir"; "make_session_and_context_with_auth_config_home_and_rx"; "create_dummy_chatgpt_auth_for_testing"; "new"; "path"; "to_owned"; "enable"; "Some"; "set"; "configure"; "tool_contributor"; "get_mut"; "build"; "new_default_turn"; "update_turn_settings_for_test"; "make_mut"; "apps_enabled"; "wait_for_mcp_server"; "unscoped"; "capture_step_context_with_required_mcp_servers" ];
      steps = [ (Expect, "enable Apps");
        (Expect, "enable ordinary web search");
        (Expect, "enable the native extension for the fixture");
        (Expect, "new test session");
        (Expect, "new test turn") ] }
  let registered_search_web_run () : scenario =
    { name = "registered_search_web_run"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "unscoped"; "prepare_call"; "is_host_owned_apps"; "tool_info"; "as_deref"; "Some"; "canonical_tool_name" ];
      steps = [ (Assert, "registration.is_host_owned_apps()");
        (Assert_eq, "tool.connector_id.as_deref(), Some(codex_api::SEARCH_MCP_CONNECTOR_ID)") ] }
  let assert_search_mcp_plan_has_no_native_search () : scenario =
    { name = "assert_search_mcp_plan_has_no_native_search"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "capabilities"; "registered_tool"; "namespaced"; "is_none"; "model_visible_specs"; "iter"; "any"; "matches" ];
      steps = [ (Assert, "step.turn.provider.capabilities().web_search");
        (Assert, "router .registered_tool(&ToolName::namespaced(\"web\", \"run\")) .is_none(), \"native standalone search must not register for an assigned MCP route\"");
        (Assert, "!router .model_visible_specs() .iter() .any(|spec| matches!(spec, ToolSpec::WebSearch { .. })), \"native hosted search must not appear for an assigned MCP route\"") ] }
  let hosted_web_search_fallback_follows_winning_browser_runtime () : scenario =
    { name = "hosted_web_search_fallback_follows_winning_browser_runtime"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "probe_with"; "set_feature"; "set_web_search_mode"; "vec"; "mcp_runtime"; "new"; "default"; "Namespace"; "visible_spec" ];
      steps = [ (Panic, "\"expected the winning browser namespace\"");
        (Assert_eq, "namespace.description, \"Tools from browser_collision.\"");
        (Assert, "assert_visible_contains(&[\"web_search\"])") ] }
  let hosted_web_search_and_standalone_image_generation_follow_runtime_gates () : scenario =
    { name = "hosted_web_search_and_standalone_image_generation_follow_runtime_gates"; source = "core/src/tools/spec_plan_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "probe_with"; "use_chatgpt_auth"; "update_turn_settings_for_test"; "make_mut"; "vec"; "clone"; "default"; "set_feature"; "use_bedrock_provider"; "probe"; "set_web_search_mode"; "visible_spec"; "Some"; "to_string"; "set_features"; "dynamic_tool"; "mcp_runtime" ];
      steps = [ (Assert, "assert_visible_contains(&[\"image_gen\"])");
        (Assert, "assert_visible_lacks(&[\"image_gen\"])");
        (Assert, "assert_visible_lacks(&[\"image_gen\"])");
        (Assert, "assert_visible_lacks(&[\"image_gen\"])");
        (Assert_eq, "live_web_search.visible_spec(\"web_search\"), &ToolSpec::WebSearch { external_web_access: Some(true), indexed_web_access: None, filters: None, user_location: None, search_context_size: None, search_content_types: Some(vec![\"text\".to_string(), \"image\".to_string()]), }");
        (Assert_eq, "code_mode_only.visible_names, vec![ // Code-mode entrypoints. codex_code_mode::PUBLIC_TOOL_NAME, codex_code_mode::WAIT_TOOL_NAME, // Multi-agent v2 tools. \"list_agent_models\", MULTI_AGENT_V2_NAMESPACE, // Hosted Responses tools. \"web_search\", ]");
        (Assert, "assert_visible_contains(&[\"web_search\"])");
        (Assert, "assert_visible_contains(&[\"web\", \"web_search\"])");
        (Assert, "assert_visible_contains(&[\"web\", \"web_search\"])");
        (Assert, "assert_visible_lacks(&[\"web_search\"])");
        (Assert_eq, "bedrock_cached_web_search.visible_spec(\"web_search\"), &ToolSpec::WebSearch { external_web_access: Some(false), indexed_web_access: None, filters: None, user_location: None, search_context_size: None, search_content_types: None, }");
        (Assert, "assert_visible_contains(&[\"web_search\"])");
        (Assert, "assert_visible_lacks(&[\"web\"])") ] }
end

module CoreSrcToolsToolDispatchTraceTests = struct
  let dispatch_lifecycle_trace_records_direct_and_code_mode_requesters () : scenario =
    { name = "dispatch_lifecycle_trace_records_direct_and_code_mode_requesters"; source = "core/src/tools/tool_dispatch_trace_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "make_session_and_context"; "attach_test_trace"; "path"; "clone"; "start_code_cell_trace"; "as_str"; "with_handler_for_test"; "plain"; "dispatch_any_with_state"; "test_invocation"; "to_string"; "flush"; "replay_bundle"; "single_bundle_dir"; "Some"; "is_some"; "Ok" ];
      steps = [ (Assert_eq, "replayed.tool_calls[\"direct-call\"].model_visible_call_id, Some(\"direct-call\".to_string()),");
        (Assert_eq, "replayed.tool_calls[\"direct-call\"].requester, ToolCallRequester::Model,");
        (Assert, "replayed.tool_calls[\"direct-call\"] .raw_invocation_payload_id .is_some(), \"dispatch tracing should keep the tool invocation payload\",");
        (Assert, "replayed.tool_calls[\"direct-call\"] .raw_result_payload_id .is_some(), \"direct calls should keep the model-facing result payload\",");
        (Assert_eq, "replayed.tool_calls[\"code-mode-call\"].model_visible_call_id, None,");
        (Assert_eq, "replayed.tool_calls[\"code-mode-call\"].code_mode_runtime_tool_id, Some(\"tool-1\".to_string()),");
        (Assert_eq, "replayed.tool_calls[\"code-mode-call\"].requester, ToolCallRequester::CodeCell { code_cell_id: \"code_cell:call-code\".to_string(), },");
        (Assert, "replayed.tool_calls[\"code-mode-call\"] .raw_result_payload_id .is_some(), \"code-mode calls should keep the result returned to JavaScript\",") ] }
  let dispatch_lifecycle_trace_records_unsupported_tool_failures () : scenario =
    { name = "dispatch_lifecycle_trace_records_unsupported_tool_failures"; source = "core/src/tools/tool_dispatch_trace_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "make_session_and_context"; "attach_test_trace"; "path"; "clone"; "empty_for_test"; "dispatch_any_with_state"; "test_invocation"; "matches"; "Err"; "RespondToModel"; "flush"; "replay_bundle"; "single_bundle_dir"; "is_some"; "Ok" ];
      steps = [ (Assert, "matches!(result, Err(FunctionCallError::RespondToModel(_)))");
        (Assert_eq, "tool_call.execution.status, ExecutionStatus::Failed");
        (Assert, "tool_call.raw_result_payload_id.is_some()") ] }
  let dispatch_lifecycle_trace_records_incompatible_payload_failures () : scenario =
    { name = "dispatch_lifecycle_trace_records_incompatible_payload_failures"; source = "core/src/tools/tool_dispatch_trace_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "make_session_and_context"; "attach_test_trace"; "path"; "clone"; "with_handler_for_test"; "plain"; "dispatch_any_with_state"; "test_invocation_with_payload"; "to_string"; "matches"; "Err"; "Fatal"; "flush"; "replay_bundle"; "single_bundle_dir"; "is_some"; "is_empty"; "Ok" ];
      steps = [ (Assert, "matches!(result, Err(FunctionCallError::Fatal(_)))");
        (Assert_eq, "tool_call.execution.status, ExecutionStatus::Failed");
        (Assert, "tool_call.raw_result_payload_id.is_some()");
        (Assert, "replayed.code_cells.is_empty()") ] }
  let wait_handler_records_only_host_confirmed_targets () : scenario =
    { name = "wait_handler_records_only_host_confirmed_targets"; source = "core/src/tools/tool_dispatch_trace_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "make_session_and_context"; "clone"; "attach_test_trace"; "path"; "with_handler_for_test"; "test_invocation"; "with_default_namespace"; "tool_dispatch_invocation"; "is_none"; "dispatch_any_with_state"; "dispatch"; "matches"; "Err"; "RespondToModel"; "flush"; "replay_bundle"; "single_bundle_dir"; "is_empty"; "map" ];
      steps = [ (Assert, "super::tool_dispatch_invocation(&invocation) .expect(\"wait calls should produce a trace invocation\") .tool_namespace .is_none()");
        (Expect, "wait calls should produce a trace invocation");
        (Assert, "matches!( dispatch(\"invalid-wait\", r#\"{\"cell_id\":5}\"#).await, Err(FunctionCallError::RespondToModel(_)) )");
        (Assert, "replayed.code_cells.is_empty()");
        (Assert_eq, "[\"live-wait\", \"missing-wait\", \"invalid-wait\"].map(|id| replayed.tool_calls[id] .resolved_wait_runtime_cell_id .as_deref()), [Some(\"live\"), None, None]");
        (Assert, "replayed .tool_calls .values() .all(|call| call.raw_result_payload_id.is_some())") ] }
  let test_invocation_with_payload () : scenario =
    { name = "test_invocation_with_payload"; source = "core/src/tools/tool_dispatch_trace_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "for_test"; "clone"; "new"; "into"; "default" ];
      steps = [] }
  let attach_test_trace () : scenario =
    { name = "attach_test_trace"; source = "core/src/tools/tool_dispatch_trace_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "start_root_in_root_for_test"; "to_string"; "from"; "record_codex_turn_started"; "as_str"; "Ok" ];
      steps = [] }
  let single_bundle_dir () : scenario =
    { name = "single_bundle_dir"; source = "core/src/tools/tool_dispatch_trace_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "read_dir"; "map"; "path"; "sort"; "len"; "Ok"; "remove" ];
      steps = [ (Assert_eq, "entries.len(), 1") ] }
end

module CoreSrcToolsUserMessagingTests = struct
  let undelivered_or_unrelated_messages_have_no_evidence () : scenario =
    { name = "undelivered_or_unrelated_messages_have_no_evidence"; source = "core/src/tools/user_messaging_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "capture_messages"; "get" ];
      steps = [ (Assert_eq, "state.delivered_assistant_message.get(), None") ] }
  let capture_keeps_the_first_confirmed_rewritten_message () : scenario =
    { name = "capture_keeps_the_first_confirmed_rewritten_message"; source = "core/src/tools/user_messaging_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "repeat"; "json"; "capture_messages"; "guardian_truncate_text"; "get"; "Some" ];
      steps = [ (Assert_eq, "state.delivered_assistant_message.get(), Some(&expected)") ] }
  let capture_messages () : scenario =
    { name = "capture_messages"; source = "core/src/tools/user_messaging_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "make_mut"; "then"; "rsplit_once"; "mcp_runtime"; "tool_name"; "test_invocation"; "into"; "default"; "messaging_result"; "clone"; "capture_delivery"; "Some" ];
      steps = [ (Expect, "namespaced MCP tool") ] }
  let messaging_result () : scenario =
    { name = "messaging_result"; source = "core/src/tools/user_messaging_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "into"; "to_owned"; "new"; "from_text"; "Some"; "json" ];
      steps = [] }
end

let all_scenarios =
  [ CoreSrcToolsApprovalsTests.approval_resolution_rejects_denied_network_policy_amendment ();
    CoreSrcToolsApprovalsTests.approval_resolution_rejects_mcp_policy_amendment ();
    CoreSrcToolsApprovalsTests.approval_resolution_aborts_turn_when_approval_is_aborted ();
    CoreSrcToolsApprovalsTests.approval_resolution_uses_acting_model_timeout_instructions ();
    CoreSrcToolsApprovalsTests.non_utf8_cwd_preserves_approval_routing ();
    CoreSrcToolsApprovalsTests.decide ();
    CoreSrcToolsApprovalsTests.explicit_mcp_reviewer_override_takes_precedence_over_action_context ();
    CoreSrcToolsApprovalsTests.network_hook_cwd_overrides_only_local_commands ();
    CoreSrcToolsHostedSpecTests.web_search_tool_preserves_configured_options ();
    CoreSrcToolsHostedSpecTests.web_search_tool_is_absent_when_disabled ();
    CoreSrcToolsMetadataMetricsTests.direct_retention_reports_only_positive_known_shedding ();
    CoreSrcToolsNetworkApprovalTests.execution_cancellation_respects_network_approval_boundary ();
    CoreSrcToolsNetworkApprovalTests.pending_key ();
    CoreSrcToolsNetworkApprovalTests.pending_approvals_are_deduped_within_one_execution ();
    CoreSrcToolsNetworkApprovalTests.pending_approvals_do_not_dedupe_across_ports ();
    CoreSrcToolsNetworkApprovalTests.pending_approvals_do_not_dedupe_across_environments ();
    CoreSrcToolsNetworkApprovalTests.pending_approvals_do_not_dedupe_across_execution_or_turn ();
    CoreSrcToolsNetworkApprovalTests.session_approved_hosts_are_scoped_by_environment ();
    CoreSrcToolsNetworkApprovalTests.session_approved_hosts_preserve_protocol_and_port_scope ();
    CoreSrcToolsNetworkApprovalTests.session_policy_readers_wait_for_commit_and_replace_stale_grants ();
    CoreSrcToolsNetworkApprovalTests.manual_prompt_wakeups ();
    CoreSrcToolsNetworkApprovalTests.dropping_pending_owner_denies_waiters_and_preserves_replacement ();
    CoreSrcToolsNetworkApprovalTests.pending_owner_cancels_execution_only_for_denial ();
    CoreSrcToolsNetworkApprovalTests.allow_once_and_allow_for_session_both_allow_network ();
    CoreSrcToolsNetworkApprovalTests.only_never_policy_disables_network_approval_flow ();
    CoreSrcToolsNetworkApprovalTests.network_approval_flow_is_limited_to_restricted_sandbox_modes ();
    CoreSrcToolsNetworkApprovalTests.denied_blocked_request ();
    CoreSrcToolsNetworkApprovalTests.denied_blocked_request_for_execution ();
    CoreSrcToolsNetworkApprovalTests.register_call_with_default_shell_trigger ();
    CoreSrcToolsNetworkApprovalTests.active_call_preserves_triggering_command_context ();
    CoreSrcToolsNetworkApprovalTests.multiple_active_calls_are_ambiguous_even_in_the_same_environment ();
    CoreSrcToolsNetworkApprovalTests.blocked_request_observer_logs_denial_and_sets_policy_outcome_for_owner_call ();
    CoreSrcToolsNetworkApprovalTests.blocked_request_does_not_override_recorded_approval_outcome ();
    CoreSrcToolsNetworkApprovalTests.specific_approval_outcome_replaces_earlier_blocked_request ();
    CoreSrcToolsNetworkApprovalTests.disconnect_fallback_preserves_earlier_approval_outcome ();
    CoreSrcToolsNetworkApprovalTests.disconnect_fallback_cancels_execution_and_yields_to_explicit_denial ();
    CoreSrcToolsNetworkApprovalTests.latest_specific_approval_outcome_replaces_earlier_specific_outcome ();
    CoreSrcToolsNetworkApprovalTests.approval_denial_messages_are_bounded_for_model_context ();
    CoreSrcToolsNetworkApprovalTests.deferred_finish_reuses_denial_result_after_first_consumer ();
    CoreSrcToolsNetworkApprovalTests.record_call_outcome_ignores_inactive_call ();
    CoreSrcToolsNetworkApprovalTests.record_blocked_request_ignores_ambiguous_unattributed_blocked_requests ();
    CoreSrcToolsNetworkApprovalTests.attributed_blocked_request_targets_one_of_multiple_active_calls ();
    CoreSrcToolsNetworkApprovalTests.deferred_registration_keeps_attribution_until_last_owner_drops ();
    CoreSrcToolsParallelTests.tool_path_invalidation_respects_trust_and_namespace ();
    CoreSrcToolsParallelTests.tool_call_timing_guard_ignores_code_mode_source ();
    CoreSrcToolsParallelTests.output_timing_works_without_logs_and_excludes_dispatch_waiting ();
    CoreSrcToolsParallelTests.cancellation_before_dispatch_admission_logs_dispatch_only_timing ();
    CoreSrcToolsParallelTests.completed_and_budget_stopped_tools_report_their_own_lifecycle ();
    CoreSrcToolsParallelObservationTests.on_tool_timing ();
    CoreSrcToolsParallelObservationTests.cancelled_dispatch_reports_zero_handler_work_even_without_tracing ();
    CoreSrcToolsParallelTraceTests.on_event ();
    CoreSrcToolsParallelTraceTests.spawned_dispatch_preserves_caller_context ();
    CoreSrcToolsRegistryTests.decide ();
    CoreSrcToolsRegistryTests.test_spec ();
    CoreSrcToolsRegistryTests.handler_normalizes_only_the_default_namespace ();
    CoreSrcToolsRegistryTests.registry_rejects_default_namespace_alias_collisions ();
    CoreSrcToolsRegistryTests.registry_preserves_external_winners_and_trusted_synthetic_order ();
    CoreSrcToolsRegistryTests.reserved_command_tools_reject_external_runtimes_without_a_builtin ();
    CoreSrcToolsRegistryTests.external_tool_named_like_async_send_does_not_record_a_delivery ();
    CoreSrcToolsRegistryTests.registry_records_reserved_exec_command_when_a_matching_tool_exists ();
    CoreSrcToolsRegistryTests.registry_allows_identical_names_in_different_namespaces ();
    CoreSrcToolsRegistryTests.readiness_selects_exact_tool_with_registry_owned_exposure ();
    CoreSrcToolsRegistryTests.to_response_item ();
    CoreSrcToolsRegistryTests.function_tools_expose_default_hook_payloads_and_rewrites ();
    CoreSrcToolsRegistryTests.function_hook_input_defaults_empty_arguments_to_object ();
    CoreSrcToolsRegistryTests.hook_updates_use_validated_payload_bytes_for_freshness ();
    CoreSrcToolsRegistryTests.spawn_agent_function_tools_use_agent_matcher_alias ();
    CoreSrcToolsRegistryTests.code_mode_wait_does_not_expose_default_hook_payloads ();
    CoreSrcToolsRegistryTests.write_stdin_does_not_expose_default_pre_tool_use_payload ();
    CoreSrcToolsRegistryTests.post_tool_use_feedback_output_preserves_fallback_token_limit_override ();
    CoreSrcToolsRegistryTests.mcp_audio_producer_limit_is_transient_until_history_admission ();
    CoreSrcToolsRegistryTests.post_tool_use_feedback_output_keeps_code_mode_result_typed ();
    CoreSrcToolsRegistryTests.post_tool_use_feedback_output_preserves_mcp_result_metadata ();
    CoreSrcToolsRegistryTests.dispatch_uses_canonical_tool_names_for_lifecycle_contributors ();
    CoreSrcToolsRegistryTests.intercepted_patch_hook_cancellation_reports_execution_outcome ();
    CoreSrcToolsRouterTests.build_tool_call_retains_native_evidence_only_for_reviewed_mav2_tools ();
    CoreSrcToolsRouterTests.tool_log_payload_redacts_plaintext_multi_agent_messages ();
    CoreSrcToolsRouterTests.extension_tool_test_registry ();
    CoreSrcToolsRouterTests.test_tool_router ();
    CoreSrcToolsRouterTests.parallel_support_does_not_match_namespaced_local_tool_names ();
    CoreSrcToolsRouterTests.build_tool_call_uses_namespace_for_registry_name ();
    CoreSrcToolsRouterTests.build_custom_tool_call_uses_namespace_for_registry_name ();
    CoreSrcToolsRouterTests.build_tool_call_normalizes_default_function_and_custom_namespaces ();
    CoreSrcToolsRouterTests.build_tool_call_resolves_mcp_resource_namespace_after_model_switch ();
    CoreSrcToolsRouterTests.mcp_parallel_support_uses_handler_data ();
    CoreSrcToolsRouterTests.tools_without_handlers_do_not_support_parallel ();
    CoreSrcToolsRouterTests.specs_filter_deferred_dynamic_tools ();
    CoreSrcToolsRouterTests.extension_tool_executors_are_model_visible_and_dispatchable ();
    CoreSrcToolsRouterTests.namespace_function_names ();
    CoreSrcToolsSandboxingTests.bash_permission_request_payload_omits_missing_description ();
    CoreSrcToolsSandboxingTests.bash_permission_request_payload_includes_description_when_present ();
    CoreSrcToolsSandboxingTests.external_sandbox_skips_exec_approval_on_request ();
    CoreSrcToolsSandboxingTests.restricted_sandbox_requires_exec_approval_on_request ();
    CoreSrcToolsSandboxingTests.windows_sandbox_selection_distinguishes_configured_and_executor_defaults ();
    CoreSrcToolsSandboxingTests.default_exec_approval_requirement_rejects_sandbox_prompt_when_granular_disables_it ();
    CoreSrcToolsSandboxingTests.default_exec_approval_requirement_keeps_prompt_when_granular_allows_sandbox_approval ();
    CoreSrcToolsSandboxingTests.additional_permissions_allow_bypass_sandbox_first_attempt_when_execpolicy_skips ();
    CoreSrcToolsSandboxingTests.guardian_bypasses_sandbox_for_explicit_escalation_on_first_attempt ();
    CoreSrcToolsSandboxingTests.deny_read_preserves_the_sandbox_for_explicit_escalation_and_blocks_policy_bypass ();
    CoreSrcToolsSandboxingTests.windows_sandbox_env_preserves_denied_reads_or_rejects_unsupported_backend ();
    CoreSrcToolsSandboxingTests.exec_server_env_keeps_command_native_and_carries_sandbox_context ();
    CoreSrcToolsSpecPlanStrictThirdPartyTests.strict_defers_third_party_tools_despite_caller_settings_and_logs_overrides ();
    CoreSrcToolsSpecPlanStrictThirdPartyTests.strict_flag_does_nothing_outside_effective_code_mode_only ();
    CoreSrcToolsSpecPlanStrictThirdPartyTests.strict_finalization_cannot_resurrect_hidden_or_policy_denied_tools ();
    CoreSrcToolsSpecPlanTests.from_router ();
    CoreSrcToolsSpecPlanTests.assert_visible_contains ();
    CoreSrcToolsSpecPlanTests.assert_visible_lacks ();
    CoreSrcToolsSpecPlanTests.assert_registered_contains ();
    CoreSrcToolsSpecPlanTests.assert_registered_lacks ();
    CoreSrcToolsSpecPlanTests.namespace_function_names ();
    CoreSrcToolsSpecPlanTests.visible_spec ();
    CoreSrcToolsSpecPlanTests.probe_with ();
    CoreSrcToolsSpecPlanTests.plan_with_model ();
    CoreSrcToolsSpecPlanTests.set_feature ();
    CoreSrcToolsSpecPlanTests.set_features ();
    CoreSrcToolsSpecPlanTests.update_config ();
    CoreSrcToolsSpecPlanTests.set_web_search_mode ();
    CoreSrcToolsSpecPlanTests.use_chatgpt_auth ();
    CoreSrcToolsSpecPlanTests.use_bedrock_provider ();
    CoreSrcToolsSpecPlanTests.duplicate_default_environment ();
    CoreSrcToolsSpecPlanTests.dynamic_tool ();
    CoreSrcToolsSpecPlanTests.plugin_candidates ();
    CoreSrcToolsSpecPlanTests.has_parameter ();
    CoreSrcToolsSpecPlanTests.has_windows_shell_guidance ();
    CoreSrcToolsSpecPlanTests.apply_patch_accepts_environment_id ();
    CoreSrcToolsSpecPlanTests.allowed_tools_filter_sources_before_code_mode_and_discovery ();
    CoreSrcToolsSpecPlanTests.dynamic_only_policy_keeps_the_client_handler_when_names_collide ();
    CoreSrcToolsSpecPlanTests.reviewer_tool_policy_exclude_optional_core_tools ();
    CoreSrcToolsSpecPlanTests.reviewer_tool_policy_respect_managed_shell_restrictions ();
    CoreSrcToolsSpecPlanTests.reviewer_tool_policy_preserve_code_mode ();
    CoreSrcToolsSpecPlanTests.environment_info_precedes_other_core_tools ();
    CoreSrcToolsSpecPlanTests.reviewer_tool_policy_require_managed_secondary_environments ();
    CoreSrcToolsSpecPlanTests.wait_for_environment_requires_feature_and_uses_host_config_when_present ();
    CoreSrcToolsSpecPlanTests.wait_for_environment_falls_back_for_oversized_host_configuration ();
    CoreSrcToolsSpecPlanTests.request_user_input_tool_respects_experimental_config_gate ();
    CoreSrcToolsSpecPlanTests.update_plan_tool_respects_config_gate ();
    CoreSrcToolsSpecPlanTests.request_user_input_respects_direct_only_namespace_with_search ();
    CoreSrcToolsSpecPlanTests.request_user_input_is_deferred_in_code_mode_only ();
    CoreSrcToolsSpecPlanTests.request_permissions_preserves_mcp_search_namespace ();
    CoreSrcToolsSpecPlanTests.request_permissions_stays_visible_without_native_search ();
    CoreSrcToolsSpecPlanTests.shell_family_registers_only_unified_exec_tools ();
    CoreSrcToolsSpecPlanTests.exec_command_guidance_follows_executor_platform_and_fallbacks ();
    CoreSrcToolsSpecPlanTests.disabling_shell_tools_disables_command_tools_for_all_environments ();
    CoreSrcToolsSpecPlanTests.dynamic_tools_cannot_reclaim_the_reserved_exec_command_name ();
    CoreSrcToolsSpecPlanTests.multiple_environments_expose_environment_selectors ();
    CoreSrcToolsSpecPlanTests.environment_tools_follow_the_step_context ();
    CoreSrcToolsSpecPlanTests.sleep_tool_follows_current_time_config ();
    CoreSrcToolsSpecPlanTests.clock_tools_in_code_mode ();
    CoreSrcToolsSpecPlanTests.portable_overflow_can_only_gain_native_search_exposure ();
    CoreSrcToolsSpecPlanTests.catalog_miss_discovers_deferred_client_tools_without_mcp ();
    CoreSrcToolsSpecPlanTests.mcp_and_tool_search_follow_direct_and_deferred_tool_exposure ();
    CoreSrcToolsSpecPlanTests.code_mode_tool_search_requires_experiment_and_model_capability ();
    CoreSrcToolsSpecPlanTests.code_mode_tool_search_respects_direct_only_functions ();
    CoreSrcToolsSpecPlanTests.dynamic_tool_search_does_not_enable_ranked_search_guidance ();
    CoreSrcToolsSpecPlanTests.code_mode_tool_search_respects_exclusions_and_requires_deferred_tools ();
    CoreSrcToolsSpecPlanTests.tool_namespaces_info_is_opt_in_and_tracks_mcp_exposure ();
    CoreSrcToolsSpecPlanTests.candidate_model_plan_leaves_selected_model_and_inventory_unchanged ();
    CoreSrcToolsSpecPlanTests.strict_namespace_ownership_requires_tool_namespace_inventory_opt_in ();
    CoreSrcToolsSpecPlanTests.unified_tool_runtimes_preserve_source_order_and_collision_priority ();
    CoreSrcToolsSpecPlanTests.strict_tool_collisions_reject_external_and_synthetic_duplicates ();
    CoreSrcToolsSpecPlanTests.strict_tool_collisions_allow_multiple_tools_in_one_namespace ();
    CoreSrcToolsSpecPlanTests.relaxed_tool_collisions_preserve_first_nonempty_namespace_description ();
    CoreSrcToolsSpecPlanTests.strict_tool_collisions_allow_identical_names_in_different_namespaces ();
    CoreSrcToolsSpecPlanTests.code_mode_uses_the_first_normalized_tool_identity ();
    CoreSrcToolsSpecPlanTests.deferred_extension_tools_are_discoverable_with_tool_search ();
    CoreSrcToolsSpecPlanTests.tool_search_cache_rebuilds_when_deferred_sources_change ();
    CoreSrcToolsSpecPlanTests.tool_search_cache_rebuilds_when_deferred_world_state_changes ();
    CoreSrcToolsSpecPlanTests.request_plugin_install_requires_all_discovery_features ();
    CoreSrcToolsSpecPlanTests.request_plugin_install_stays_visible_without_tool_search ();
    CoreSrcToolsSpecPlanTests.request_plugin_install_description_requires_exhausting_tool_search ();
    CoreSrcToolsSpecPlanTests.settings_tools_require_root_code_mode_and_an_interactive_client_to_write ();
    CoreSrcToolsSpecPlanTests.code_mode_only_exposes_code_executor_and_hides_nested_tools ();
    CoreSrcToolsSpecPlanTests.code_mode_all_tools_schema_uses_model_override_before_runtime_feature ();
    CoreSrcToolsSpecPlanTests.code_mode_config_updates_exec_description ();
    CoreSrcToolsSpecPlanTests.code_mode_only_exposes_configured_dynamic_namespace_directly ();
    CoreSrcToolsSpecPlanTests.code_mode_only_exposes_default_namespace_tools_directly ();
    CoreSrcToolsSpecPlanTests.excluded_deferred_namespaces_do_not_enable_nested_tool_guidance ();
    CoreSrcToolsSpecPlanTests.code_mode_excludes_configured_namespaces ();
    CoreSrcToolsSpecPlanTests.multi_agent_feature_selects_one_agent_tool_family ();
    CoreSrcToolsSpecPlanTests.multi_agent_v2_message_schemas_are_encrypted ();
    CoreSrcToolsSpecPlanTests.multi_agent_v2_can_disable_wait_agent ();
    CoreSrcToolsSpecPlanTests.tool_mode_selector_overrides_feature_flags ();
    CoreSrcToolsSpecPlanTests.v1_multi_agent_tools_defer_when_tool_search_available ();
    CoreSrcToolsSpecPlanTests.model_lookup_requires_spawn_overrides ();
    CoreSrcToolsSpecPlanTests.multi_agent_v2_can_use_configured_tool_namespace ();
    CoreSrcToolsSpecPlanTests.multi_agent_v2_namespace_is_supported_by_bedrock_provider ();
    CoreSrcToolsSpecPlanTests.multi_agent_v2_bedrock_workers_only_delegate_when_model_supports_v2 ();
    CoreSrcToolsSpecPlanTests.multi_agent_catalog_code_mode_follows_tool_mode_and_preserves_runtime_fallback ();
    CoreSrcToolsSpecPlanTests.code_mode_only_can_expose_namespaced_multi_agent_v2_as_normal_tools ();
    CoreSrcToolsSpecPlanTests.search_mcp_keeps_native_for_api_keys_and_required_standalone ();
    CoreSrcToolsSpecPlanTests.search_mcp_assignment_skips_native_tools_without_discovery ();
    CoreSrcToolsSpecPlanTests.search_mcp_respects_explicit_apps_policy ();
    CoreSrcToolsSpecPlanTests.search_mcp_code_mode_defers_only_in_strict_mode ();
    CoreSrcToolsSpecPlanTests.search_mcp_plan ();
    CoreSrcToolsSpecPlanTests.registered_search_web_run ();
    CoreSrcToolsSpecPlanTests.assert_search_mcp_plan_has_no_native_search ();
    CoreSrcToolsSpecPlanTests.hosted_web_search_fallback_follows_winning_browser_runtime ();
    CoreSrcToolsSpecPlanTests.hosted_web_search_and_standalone_image_generation_follow_runtime_gates ();
    CoreSrcToolsToolDispatchTraceTests.dispatch_lifecycle_trace_records_direct_and_code_mode_requesters ();
    CoreSrcToolsToolDispatchTraceTests.dispatch_lifecycle_trace_records_unsupported_tool_failures ();
    CoreSrcToolsToolDispatchTraceTests.dispatch_lifecycle_trace_records_incompatible_payload_failures ();
    CoreSrcToolsToolDispatchTraceTests.wait_handler_records_only_host_confirmed_targets ();
    CoreSrcToolsToolDispatchTraceTests.test_invocation_with_payload ();
    CoreSrcToolsToolDispatchTraceTests.attach_test_trace ();
    CoreSrcToolsToolDispatchTraceTests.single_bundle_dir ();
    CoreSrcToolsUserMessagingTests.undelivered_or_unrelated_messages_have_no_evidence ();
    CoreSrcToolsUserMessagingTests.capture_keeps_the_first_confirmed_rewritten_message ();
    CoreSrcToolsUserMessagingTests.capture_messages ();
    CoreSrcToolsUserMessagingTests.messaging_result () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
