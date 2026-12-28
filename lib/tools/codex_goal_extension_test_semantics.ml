(* Completeness deepening round 13 (2026-12-24, tools
   line): test-layer semantic 1:1 bodies for
   ext/goal (57 occurrences).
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
let bodied_occurrences = 57
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)
module ExtGoalTestsAccounting = struct
  let goal_accounting_uses_turn_start_baseline_for_exact_deltas () : scenario =
    { name = "goal_accounting_uses_turn_start_baseline_for_exact_deltas";
      source = "ext/goal/tests/accounting.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "start_turn";
        "token_usage";
        "record_token_usage";
        "expect" ];
      steps = [ (Expect, "token delta should be recorded");
        (Assert_eq, "28, recorded.turn_delta");
        (Assert_eq, "28, recorded.thread_unflushed_delta") ] }
  let goal_accounting_ignores_plan_mode_turns () : scenario =
    { name = "goal_accounting_ignores_plan_mode_turns";
      source = "ext/goal/tests/accounting.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "start_turn";
        "record_token_usage";
        "token_usage" ];
      steps = [ (Assert_eq, "None, recorded") ] }
  let empty_continuations_require_three_turns_without_activity_or_goal_changes () : scenario =
    { name = "empty_continuations_require_three_turns_without_activity_or_goal_changes";
      source = "ext/goal/tests/accounting.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "into";
        "default";
        "to_string";
        "start_turn";
        "mark_turn_goal_active";
        "matches";
        "clone";
        "record_item";
        "interrupt_turn";
        "mark_goal_continuation";
        "record_tool_outcome";
        "plain";
        "reset_empty_responses";
        "then";
        "empty_response_goal";
        "finish_turn" ];
      steps = [ (Assert_eq, "(turn == blocking_turn).then(|| goal_id.to_string()), state.empty_response_goal(&id), \"interruption: {interruption}, turn: {turn}\",") ] }
  let execution_failures_do_not_transfer_to_a_replacement_goal () : scenario =
    { name = "execution_failures_do_not_transfer_to_a_replacement_goal";
      source = "ext/goal/tests/accounting.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "start_turn";
        "mark_turn_goal_active";
        "record_tool_outcome";
        "plain";
        "mark_current_turn_goal_active";
        "then";
        "to_string";
        "execution_failure_goal";
        "finish_turn";
        "reset_idle_progress_baseline_and_clear_active_goal" ];
      steps = [ (Assert_eq, "(turn == 4).then(|| \"second-goal\".to_string()), state.execution_failure_goal(&turn_id)") ] }
  let script_errors_and_failures_before_execution_do_not_block_goals () : scenario =
    { name = "script_errors_and_failures_before_execution_do_not_block_goals";
      source = "ext/goal/tests/accounting.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "start_turn";
        "mark_turn_goal_active";
        "record_tool_outcome";
        "plain";
        "execution_failure_goal";
        "finish_turn" ];
      steps = [ (Assert_eq, "None, state.execution_failure_goal(&turn_id)") ] }
  let successful_tool_resets_failures_before_an_interrupted_turn_ends () : scenario =
    { name = "successful_tool_resets_failures_before_an_interrupted_turn_ends";
      source = "ext/goal/tests/accounting.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "start_turn";
        "mark_turn_goal_active";
        "record_tool_outcome";
        "plain";
        "execution_failure_goal";
        "finish_turn" ];
      steps = [ (Assert_eq, "None, state.execution_failure_goal(&turn_id)") ] }
  let goal_accounting_preserves_concurrent_descendant_usage_across_checkpoints () : scenario =
    { name = "goal_accounting_preserves_concurrent_descendant_usage_across_checkpoints";
      source = "ext/goal/tests/accounting.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default";
        "start_turn";
        "mark_current_turn_goal_active";
        "token_usage";
        "scope";
        "spawn";
        "record_descendant_token_usage";
        "progress_snapshot";
        "expect";
        "mark_progress_accounted_for_status" ];
      steps = [ (Expect, "descendant usage should create a progress snapshot");
        (Assert_eq, "33, first.token_delta");
        (Expect, "usage received during accounting should remain pending");
        (Assert_eq, "8, second.token_delta") ] }
end
module ExtGoalTestsGoalExtensionBackend = struct
  let installed_goal_tools_create_goal_and_fill_empty_preview () : scenario =
    { name = "installed_goal_tools_create_goal_and_fill_empty_preview";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "installed_tools";
        "clone";
        "tool_by_name";
        "tool_call";
        "json";
        "handle";
        "code_mode_result";
        "into_json";
        "get_thread";
        "ok_or_else";
        "anyhow";
        "as_deref" ];
      steps = [ (Assert_eq, "result, json!({ \"goal\": { \"threadId\": thread_id, \"objective\": \"ship goal extension backend\", \"status\": \"active\", \"tokenBudget\": 123, \"tokensUsed\": 0, \"timeUsedSeconds\": 0, \"createdAt\": result[\"goal\"][\"createdAt\"], \"updatedAt\": result[\"goal\"][\"updatedAt\"], }, \"remainingTokens\": 123, \"completionBudgetReport\": serde_json::Value::Null, })");
        (Assert_eq, "metadata.preview.as_deref(), Some(\"ship goal extension backend\")") ] }
  let installed_goal_tools_apply_maximum_token_budget () : scenario =
    { name = "installed_goal_tools_apply_maximum_token_budget";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "insert";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "to_string";
        "thread_goals";
        "get_thread_goal";
        "code_mode_result";
        "into_json" ];
      steps = [ (Panic, "\"goal budget above the configured maximum should fail\"");
        (Assert_eq, "error, FunctionCallError::RespondToModel( \"goal token budget 101 exceeds the maximum allowed goal token budget of 100\" .to_string() )");
        (Assert_eq, "runtime.thread_goals().get_thread_goal(thread_id).await?, None");
        (Assert_eq, "output.code_mode_result(&invocation.payload).into_json()[\"goal\"][\"tokenBudget\"], json!(100)") ] }
  let ephemeral_goal_tools_preserve_specs_but_reject_execution () : scenario =
    { name = "ephemeral_goal_tools_preserve_specs_but_reject_execution";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "installed_tools_with_start";
        "clone";
        "installed_tools";
        "new";
        "iter";
        "map";
        "spec";
        "handle";
        "tool_call";
        "tool_name";
        "json";
        "to_string" ];
      steps = [ (Assert_eq, "tools.iter().map(|tool| tool.spec()).collect::<Vec<_>>(), parent_tools .iter() .map(|tool| tool.spec()) .collect::<Vec<_>>(),");
        (Panic, "\"ephemeral goal execution should fail\"");
        (Assert_eq, "error, FunctionCallError::RespondToModel( \"Goal tools require a persistent thread.\".to_string() )") ] }
  let goal_tools_hidden_for_review_subagents () : scenario =
    { name = "goal_tools_hidden_for_review_subagents";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "installed_tools_with_start";
        "new";
        "tool_names" ];
      steps = [ (Assert_eq, "Vec::<String>::new(), tool_names(&tools)") ] }
  let installed_goal_tools_only_replace_complete_goal () : scenario =
    { name = "installed_goal_tools_only_replace_complete_goal";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "tools";
        "tool_by_name";
        "tool_call";
        "json";
        "handle";
        "to_string";
        "clone";
        "code_mode_result";
        "into_json" ];
      steps = [ (Panic, "\"duplicate create should fail\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"cannot create a new goal because this thread has an unfinished goal; complete the existing goal first\" .to_string() )");
        (Assert_eq, "json!(\"replacement goal\"), result[\"goal\"][\"objective\"]");
        (Assert_eq, "json!(\"active\"), result[\"goal\"][\"status\"]");
        (Assert_eq, "json!(0), result[\"goal\"][\"tokensUsed\"]") ] }
  let create_goal_resets_baseline_before_turn_stop_accounting () : scenario =
    { name = "create_goal_resets_baseline_before_turn_stop_accounting";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "turn_lifecycle_contributors";
        "on_turn_start";
        "default_collaboration_mode";
        "start_turn";
        "token_usage";
        "record_token_usage";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "stop_turn";
        "thread_goals";
        "get_thread_goal" ];
      steps = [ (Assert_eq, "15, goal.tokens_used");
        (Assert_eq, "ThreadGoalStatus::Active, protocol_status(goal.status)") ] }
  let tool_finish_accounts_active_goal_progress_and_emits_event () : scenario =
    { name = "tool_finish_accounts_active_goal_progress_and_emits_event";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "clear";
        "record_token_usage";
        "token_usage";
        "notify_tool_finish";
        "thread_goals";
        "get_thread_goal";
        "ok_or_else" ];
      steps = [ (Assert_eq, "23, goal.tokens_used");
        (Assert_eq, "vec![CapturedGoalEvent { event_id: \"call-shell\".to_string(), turn_id: Some(\"turn-1\".to_string()), status: ThreadGoalStatus::Active, tokens_used: 23, }], harness.sink.goal_events()") ] }
  let parallel_tool_finish_accounts_active_goal_progress_once () : scenario =
    { name = "parallel_tool_finish_accounts_active_goal_progress_once";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "token_usage";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "clear";
        "record_token_usage";
        "join";
        "notify_tool_finish";
        "thread_goals";
        "get_thread_goal";
        "ok_or_else" ];
      steps = [ (Assert_eq, "30, goal.tokens_used");
        (Assert_eq, "vec![CapturedGoalEvent { event_id: \"call-shell-1\".to_string(), turn_id: Some(\"turn-1\".to_string()), status: ThreadGoalStatus::Active, tokens_used: 30, }], harness.sink.goal_events()") ] }
  let spawned_descendant_usage_exhausts_root_goal_budget_once () : scenario =
    { name = "spawned_descendant_usage_exhausts_root_goal_budget_once";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "spawn_child";
        "spawn_child_with_source";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "record_token_usage";
        "token_usage";
        "input_token_usage";
        "record_token_usage_with_last";
        "notify_tool_finish" ];
      steps = [ (Assert_eq, "62, goal.tokens_used");
        (Assert_eq, "codex_state::ThreadGoalStatus::BudgetLimited, goal.status") ] }
  let grandchild_usage_rolls_up_after_parent_runtime_unloads () : scenario =
    { name = "grandchild_usage_rolls_up_after_parent_runtime_unloads";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "spawn_child";
        "stop_thread";
        "input_token_usage";
        "record_token_usage_with_last";
        "notify_tool_finish";
        "thread_goals";
        "get_thread_goal" ];
      steps = [ (Assert_eq, "23, goal.tokens_used") ] }
  let subagent_usage_resets_when_root_goal_is_replaced () : scenario =
    { name = "subagent_usage_resets_when_root_goal_is_replaced";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "spawn_child";
        "input_token_usage";
        "record_token_usage_with_last";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "code_mode_result";
        "into_json";
        "stop_turn";
        "thread_goals" ];
      steps = [ (Assert_eq, "json!(25), completed.code_mode_result(&completion.payload).into_json()[\"goal\"][\"tokensUsed\"]");
        (Assert_eq, "\"replacement goal\", goal.objective");
        (Assert_eq, "9, goal.tokens_used") ] }
  let budget_limited_goal_keeps_accruing_until_turn_stop () : scenario =
    { name = "budget_limited_goal_keeps_accruing_until_turn_stop";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "clear";
        "record_token_usage";
        "token_usage";
        "notify_tool_finish";
        "stop_turn";
        "thread_goals";
        "get_thread_goal" ];
      steps = [ (Assert_eq, "35, goal.tokens_used");
        (Assert_eq, "codex_state::ThreadGoalStatus::BudgetLimited, goal.status");
        (Assert_eq, "vec![ CapturedGoalEvent { event_id: \"call-shell\".to_string(), turn_id: Some(\"turn-1\".to_string()), status: ThreadGoalStatus::BudgetLimited, tokens_used: 25, }, CapturedGoalEvent { event_id: \"turn-1:turn-stop\".to_string(), turn_id: Some(\"turn-1\".to_string()), status: ThreadGoalStatus::BudgetLimited, tokens_used: 35, }, ], harness.sink.goal_events()") ] }
  let budget_limited_goal_keeps_accounting_after_later_tool_finish () : scenario =
    { name = "budget_limited_goal_keeps_accounting_after_later_tool_finish";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "record_token_usage";
        "token_usage";
        "notify_tool_finish";
        "thread_goals";
        "get_thread_goal";
        "ok_or_else";
        "anyhow" ];
      steps = [ (Assert_eq, "35, goal.tokens_used");
        (Assert_eq, "codex_state::ThreadGoalStatus::BudgetLimited, goal.status") ] }
  let turn_error_usage_limit_accounts_progress_and_clears_accounting () : scenario =
    { name = "turn_error_usage_limit_accounts_progress_and_clears_accounting";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "clear";
        "record_token_usage";
        "token_usage";
        "notify_turn_error";
        "thread_goals";
        "get_thread_goal";
        "ok_or_else" ];
      steps = [ (Assert_eq, "23, goal.tokens_used");
        (Assert_eq, "codex_state::ThreadGoalStatus::UsageLimited, goal.status");
        (Assert_eq, "vec![ CapturedGoalEvent { event_id: \"turn-1:usage-limit-progress\".to_string(), turn_id: Some(\"turn-1\".to_string()), status: ThreadGoalStatus::Active, tokens_used: 23, }, CapturedGoalEvent { event_id: \"turn-1:usage-limit\".to_string(), turn_id: Some(\"turn-1\".to_string()), status: ThreadGoalStatus::UsageLimited, tokens_used: 23, }, ], harness.sink.goal_events()");
        (Assert_eq, "23, goal.tokens_used");
        (Assert_eq, "codex_state::ThreadGoalStatus::UsageLimited, goal.status") ] }
  let turn_error_blocks_goal () : scenario =
    { name = "turn_error_blocks_goal";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "notify_turn_error";
        "to_string";
        "thread_goals";
        "get_thread_goal";
        "ok_or_else";
        "anyhow" ];
      steps = [ (Assert_eq, "codex_state::ThreadGoalStatus::Blocked, goal.status") ] }
  let failed_execution_turns_block_goal_unless_a_tool_succeeds () : scenario =
    { name = "failed_execution_turns_block_goal_unless_a_tool_succeeds";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "notify_tool_finish_with_outcome";
        "notify_tool_finish";
        "stop_turn";
        "thread_goals";
        "get_thread_goal";
        "ok_or_else";
        "anyhow" ];
      steps = [ (Assert_eq, "expected, goal.status") ] }
  let usage_limit_budget_limited_goal_accounts_remaining_progress () : scenario =
    { name = "usage_limit_budget_limited_goal_accounts_remaining_progress";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "record_token_usage";
        "token_usage";
        "notify_tool_finish";
        "clear";
        "runtime_handle";
        "usage_limit_active_goal_for_turn";
        "map_err" ];
      steps = [ (Assert_eq, "35, goal.tokens_used");
        (Assert_eq, "codex_state::ThreadGoalStatus::UsageLimited, goal.status");
        (Assert_eq, "vec![ CapturedGoalEvent { event_id: \"turn-1:usage-limit-progress\".to_string(), turn_id: Some(\"turn-1\".to_string()), status: ThreadGoalStatus::BudgetLimited, tokens_used: 35, }, CapturedGoalEvent { event_id: \"turn-1:usage-limit\".to_string(), turn_id: Some(\"turn-1\".to_string()), status: ThreadGoalStatus::UsageLimited, tokens_used: 35, }, ], harness.sink.goal_events()") ] }
  let usage_limit_plan_turn_does_not_stop_goal () : scenario =
    { name = "usage_limit_plan_turn_does_not_stop_goal";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "start_turn_with_mode";
        "default";
        "clear";
        "runtime_handle";
        "usage_limit_active_goal_for_turn";
        "map_err";
        "thread_goals";
        "get_thread_goal";
        "ok_or_else" ];
      steps = [ (Assert_eq, "codex_state::ThreadGoalStatus::Active, goal.status");
        (Assert_eq, "Vec::<CapturedGoalEvent>::new(), harness.sink.goal_events()") ] }
  let usage_limit_stale_turn_does_not_stop_current_goal () : scenario =
    { name = "usage_limit_stale_turn_does_not_stop_current_goal";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "stop_turn";
        "clear";
        "runtime_handle";
        "usage_limit_active_goal_for_turn";
        "map_err";
        "thread_goals";
        "get_thread_goal" ];
      steps = [ (Assert_eq, "codex_state::ThreadGoalStatus::Active, goal.status");
        (Assert_eq, "Vec::<CapturedGoalEvent>::new(), harness.sink.goal_events()") ] }
  let update_goal_can_stop_and_accounts_final_progress () : scenario =
    { name = "update_goal_can_stop_and_accounts_final_progress";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "clear";
        "record_token_usage";
        "token_usage";
        "code_mode_result";
        "into_json";
        "max";
        "thread_goals" ];
      steps = [ (Assert_eq, "result, json!({ \"goal\": { \"threadId\": thread_id, \"objective\": \"ship goal extension backend\", \"status\": expected_status, \"tokenBudget\": token_budget, \"tokensUsed\": 23, \"timeUsedSeconds\": 0, \"createdAt\": result[\"goal\"][\"createdAt\"], \"updatedAt\": result[\"goal\"][\"updatedAt\"], }, \"remainingTokens\": (token_budget - 23).max(0), \"completionBudgetReport\": serde_json::Value::Null, })");
        (Assert_eq, "23, goal.tokens_used");
        (Assert_eq, "state_status, goal.status");
        (Assert_eq, "vec![ CapturedGoalEvent { event_id: \"call-update-goal\".to_string(), turn_id: Some(\"turn-1\".to_string()), status: if token_budget > 23 { ThreadGoalStatus::Active } else { ThreadGoalStatus::BudgetLimited }, tokens_used: 23, }, CapturedGoalEvent { event_id: \"call-update-goal\".to_string(), turn_id: Some(\"turn-1\".to_string()), status: expected_status, tokens_used: 23, }, ], harness.sink.goal_events()");
        (Assert_eq, "Some(goal), runtime.thread_goals().get_thread_goal(thread_id).await?") ] }
  let update_goal_rejects_resume_and_system_limit_statuses () : scenario =
    { name = "update_goal_rejects_resume_and_system_limit_statuses";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "installed_tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "to_string" ];
      steps = [ (Panic, "\"agent must not set {status}\"");
        (Assert_eq, "error, FunctionCallError::RespondToModel( \"update_goal can only mark the existing goal complete, blocked, or paused at the user's explicit request; resume, budget-limited, and usage-limited status changes are controlled by the user or system\".to_string() )") ] }
  let external_goal_mutation_start_accounts_active_goal_progress () : scenario =
    { name = "external_goal_mutation_start_accounts_active_goal_progress";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "clear";
        "record_token_usage";
        "token_usage";
        "runtime_handle";
        "prepare_external_goal_mutation";
        "map_err";
        "thread_goals" ];
      steps = [ (Assert_eq, "23, goal.tokens_used");
        (Assert_eq, "vec![CapturedGoalEvent { event_id: \"turn-1:external-goal-mutation\".to_string(), turn_id: Some(\"turn-1\".to_string()), status: ThreadGoalStatus::Active, tokens_used: 23, }], harness.sink.goal_events()") ] }
  let goal_service_external_set_active_preserves_concurrent_usage () : scenario =
    { name = "goal_service_external_set_active_preserves_concurrent_usage";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "token_usage";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "spawn_child";
        "default";
        "clear";
        "record_token_usage";
        "set_thread_goal";
        "ready";
        "input_token_usage" ];
      steps = [ (Assert_eq, "53, goal.tokens_used") ] }
  let thread_stop_unregisters_goal_runtime_from_service () : scenario =
    { name = "thread_stop_unregisters_goal_runtime_from_service";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "clone";
        "start_turn";
        "default";
        "tools";
        "tool_by_name";
        "handle";
        "tool_call";
        "json";
        "clear";
        "record_token_usage";
        "token_usage";
        "stop_thread";
        "clear_thread_goal";
        "ready";
        "goal_events" ];
      steps = [ (Assert, "harness .goal_service .clear_thread_goal(runtime.as_ref(), thread_id, std::future::ready(Ok(()))) .await?");
        (Assert_eq, "Vec::<CapturedGoalEvent>::new(), harness.sink.goal_events()") ] }
  let thread_resume_rehydrates_active_goal_idle_accounting () : scenario =
    { name = "thread_resume_rehydrates_active_goal_idle_accounting";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "thread_goals";
        "replace_thread_goal";
        "new";
        "clone";
        "resume_thread";
        "spawn_child";
        "start_turn";
        "default";
        "input_token_usage";
        "record_token_usage_with_last";
        "sleep";
        "from_millis";
        "runtime_handle";
        "prepare_external_goal_mutation";
        "map_err";
        "get_thread_goal" ];
      steps = [ (Assert_eq, "ThreadGoalStatus::Active, protocol_status(goal.status)");
        (Assert_eq, "23, goal.tokens_used");
        (Assert, "goal.time_used_seconds >= 1, \"resumed idle accounting should add elapsed wall-clock time\"");
        (Assert_eq, "vec![CapturedGoalEvent { event_id: format!(\"{thread_id}:external-goal-mutation\"), turn_id: None, status: ThreadGoalStatus::Active, tokens_used: 23, }], harness.sink.goal_events()") ] }
  let goal_service_sets_gets_and_clears_thread_goal () : scenario =
    { name = "goal_service_sets_gets_and_clears_thread_goal";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "to_owned";
        "set_thread_goal";
        "ready";
        "clone";
        "unwrap_err";
        "get_thread_goal";
        "ok_or_else";
        "anyhow";
        "get_thread";
        "as_deref";
        "clear_thread_goal" ];
      steps = [ (Assert_eq, "result.unwrap_err(), failure");
        (Assert_eq, "api.get_thread_goal(runtime.as_ref(), thread_id).await?, None");
        (Assert_eq, "set.goal, get");
        (Assert_eq, "\"ship goal API ownership\", get.objective");
        (Assert_eq, "ThreadGoalStatus::Active, get.status");
        (Assert_eq, "Some(123), get.token_budget");
        (Assert_eq, "Some(\"ship goal API ownership\"), metadata.preview.as_deref()");
        (Assert_eq, "api.clear_thread_goal( runtime.as_ref(), thread_id, std::future::ready(Err(failure.clone())) ) .await, Err(failure),");
        (Assert_eq, "api.get_thread_goal(runtime.as_ref(), thread_id).await?, Some(get)");
        (Assert, "api.clear_thread_goal(runtime.as_ref(), thread_id, std::future::ready(Ok(()))) .await?");
        (Assert_eq, "None, api.get_thread_goal(runtime.as_ref(), thread_id).await?");
        (Assert, "!api.clear_thread_goal(runtime.as_ref(), thread_id, std::future::ready(Ok(()))) .await?") ] }
  let goal_service_enforces_maximum_token_budget_on_creation_and_updates () : scenario =
    { name = "goal_service_enforces_maximum_token_budget_on_creation_and_updates";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "test_runtime";
        "test_thread_id";
        "seed_thread_metadata";
        "as_ref";
        "new";
        "set_thread_goal";
        "ready";
        "expect_err";
        "to_string";
        "get_thread_goal";
        "expect" ];
      steps = [ (Assert_eq, "goal.goal.token_budget, Some(100)");
        (Assert_eq, "error.to_string(), \"goal token budget 101 exceeds the maximum allowed goal token budget of 100\"");
        (Assert_eq, "service .get_thread_goal(runtime.as_ref(), thread_id) .await? .expect(\"goal should remain unchanged\") .token_budget, Some(100)");
        (Expect, "goal should remain unchanged");
        (Assert_eq, "goal.goal.token_budget, Some(99)");
        (Assert_eq, "goal.goal.token_budget, Some(100)") ] }
  let installed_tools () : scenario =
    { name = "installed_tools";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "installed_tools_with_start" ];
      steps = [] }
  let installed_tools_with_start () : scenario =
    { name = "installed_tools_with_start";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "new";
        "install_with_backend";
        "disabled";
        "build";
        "to_string";
        "thread_lifecycle_contributors";
        "on_thread_start";
        "tool_contributors";
        "iter";
        "flat_map";
        "tools_for_step";
        "collect" ];
      steps = [] }
  let spawn_child () : scenario =
    { name = "spawn_child";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "from_string";
        "level_id";
        "spawn_child_with_source" ];
      steps = [] }
  let spawn_child_with_source () : scenario =
    { name = "spawn_child_with_source";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "new";
        "level_id";
        "to_string";
        "thread_lifecycle_contributors";
        "on_thread_start";
        "clone" ];
      steps = [] }
  let start_turn_with_mode () : scenario =
    { name = "start_turn_with_mode";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "new";
        "default_collaboration_mode";
        "turn_lifecycle_contributors";
        "on_turn_start" ];
      steps = [] }
  let stop_turn () : scenario =
    { name = "stop_turn";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "new";
        "turn_lifecycle_contributors";
        "on_turn_stop" ];
      steps = [] }
  let record_token_usage_with_last () : scenario =
    { name = "record_token_usage_with_last";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "new";
        "clone";
        "token_usage_contributors";
        "on_token_usage" ];
      steps = [] }
  let resume_thread () : scenario =
    { name = "resume_thread";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "thread_lifecycle_contributors";
        "on_thread_resume" ];
      steps = [] }
  let stop_thread () : scenario =
    { name = "stop_thread";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "thread_lifecycle_contributors";
        "on_thread_stop" ];
      steps = [] }
  let notify_tool_finish_with_outcome () : scenario =
    { name = "notify_tool_finish_with_outcome";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "new";
        "plain";
        "tool_lifecycle_contributors";
        "on_tool_finish" ];
      steps = [] }
  let notify_turn_error () : scenario =
    { name = "notify_turn_error";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "new";
        "turn_lifecycle_contributors";
        "on_turn_error";
        "to_codex_protocol_error";
        "details" ];
      steps = [] }
  let tool_by_name () : scenario =
    { name = "tool_by_name";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "iter";
        "find";
        "tool_name";
        "namespaced";
        "expect" ];
      steps = [ (Expect, "requested goal tool should exist") ] }
  let test_runtime () : scenario =
    { name = "test_runtime";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "new";
        "init";
        "new_for_testing";
        "keep";
        "as_path";
        "abs";
        "to_string" ];
      steps = [] }
  let test_thread_id () : scenario =
    { name = "test_thread_id";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "from_string";
        "map_err" ];
      steps = [] }
  let seed_thread_metadata () : scenario =
    { name = "seed_thread_metadata";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "new";
        "sqlite";
        "home";
        "join";
        "now";
        "upsert_thread";
        "build" ];
      steps = [] }
  let goal_events () : scenario =
    { name = "goal_events";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "events";
        "iter";
        "filter_map";
        "clone";
        "collect" ];
      steps = [] }
  let emit_warning () : scenario =
    { name = "emit_warning";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [];
      steps = [ (Panic, "\"goal extension tests do not emit warnings\"") ] }
  let default_collaboration_mode () : scenario =
    { name = "default_collaboration_mode";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "to_string" ];
      steps = [] }
  let input_token_usage () : scenario =
    { name = "input_token_usage";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "default" ];
      steps = [] }
  let protocol_status () : scenario =
    { name = "protocol_status";
      source = "ext/goal/tests/goal_extension_backend.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [];
      steps = [] }
end
module ExtGoalTestsSteering = struct
  let enabled_checklist_preserves_the_original_continuation_prompt () : scenario =
    { name = "enabled_checklist_preserves_the_original_continuation_prompt";
      source = "ext/goal/tests/steering.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "test_goal";
        "parse";
        "include_str";
        "expect";
        "render";
        "into";
        "new";
        "from_static";
        "continuation_request" ];
      steps = [ (Expect, "original continuation template");
        (Expect, "render original continuation prompt");
        (Assert_eq, "request.input, TurnInput::ResponseItem(expected)") ] }
  let disabled_checklist_preserves_goal_text_that_mentions_the_tool () : scenario =
    { name = "disabled_checklist_preserves_goal_text_that_mentions_the_tool";
      source = "ext/goal/tests/steering.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "continuation_request";
        "test_goal";
        "as_ref";
        "expect";
        "as_slice";
        "contains" ];
      steps = [ (Expect, "goal context");
        (Assert_eq, "entry.kind, AdditionalContextKind::Untrusted");
        (Assert_eq, "entry.value, objective");
        (Panic, "\"expected goal continuation message\"");
        (Panic, "\"expected goal continuation text\"");
        (Assert, "!text.contains(objective)");
        (Assert, "!text.contains(\"If update_plan is available\")");
        (Assert, "text.contains(\"Completion audit:\")") ] }
  let test_goal () : scenario =
    { name = "test_goal";
      source = "ext/goal/tests/steering.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "new";
        "to_string" ];
      steps = [] }
end
let all_scenarios : scenario list =
  [ ExtGoalTestsAccounting.goal_accounting_uses_turn_start_baseline_for_exact_deltas ();
    ExtGoalTestsAccounting.goal_accounting_ignores_plan_mode_turns ();
    ExtGoalTestsAccounting.empty_continuations_require_three_turns_without_activity_or_goal_changes ();
    ExtGoalTestsAccounting.execution_failures_do_not_transfer_to_a_replacement_goal ();
    ExtGoalTestsAccounting.script_errors_and_failures_before_execution_do_not_block_goals ();
    ExtGoalTestsAccounting.successful_tool_resets_failures_before_an_interrupted_turn_ends ();
    ExtGoalTestsAccounting.goal_accounting_preserves_concurrent_descendant_usage_across_checkpoints ();
    ExtGoalTestsGoalExtensionBackend.installed_goal_tools_create_goal_and_fill_empty_preview ();
    ExtGoalTestsGoalExtensionBackend.installed_goal_tools_apply_maximum_token_budget ();
    ExtGoalTestsGoalExtensionBackend.ephemeral_goal_tools_preserve_specs_but_reject_execution ();
    ExtGoalTestsGoalExtensionBackend.goal_tools_hidden_for_review_subagents ();
    ExtGoalTestsGoalExtensionBackend.installed_goal_tools_only_replace_complete_goal ();
    ExtGoalTestsGoalExtensionBackend.create_goal_resets_baseline_before_turn_stop_accounting ();
    ExtGoalTestsGoalExtensionBackend.tool_finish_accounts_active_goal_progress_and_emits_event ();
    ExtGoalTestsGoalExtensionBackend.parallel_tool_finish_accounts_active_goal_progress_once ();
    ExtGoalTestsGoalExtensionBackend.spawned_descendant_usage_exhausts_root_goal_budget_once ();
    ExtGoalTestsGoalExtensionBackend.grandchild_usage_rolls_up_after_parent_runtime_unloads ();
    ExtGoalTestsGoalExtensionBackend.subagent_usage_resets_when_root_goal_is_replaced ();
    ExtGoalTestsGoalExtensionBackend.budget_limited_goal_keeps_accruing_until_turn_stop ();
    ExtGoalTestsGoalExtensionBackend.budget_limited_goal_keeps_accounting_after_later_tool_finish ();
    ExtGoalTestsGoalExtensionBackend.turn_error_usage_limit_accounts_progress_and_clears_accounting ();
    ExtGoalTestsGoalExtensionBackend.turn_error_blocks_goal ();
    ExtGoalTestsGoalExtensionBackend.failed_execution_turns_block_goal_unless_a_tool_succeeds ();
    ExtGoalTestsGoalExtensionBackend.usage_limit_budget_limited_goal_accounts_remaining_progress ();
    ExtGoalTestsGoalExtensionBackend.usage_limit_plan_turn_does_not_stop_goal ();
    ExtGoalTestsGoalExtensionBackend.usage_limit_stale_turn_does_not_stop_current_goal ();
    ExtGoalTestsGoalExtensionBackend.update_goal_can_stop_and_accounts_final_progress ();
    ExtGoalTestsGoalExtensionBackend.update_goal_rejects_resume_and_system_limit_statuses ();
    ExtGoalTestsGoalExtensionBackend.external_goal_mutation_start_accounts_active_goal_progress ();
    ExtGoalTestsGoalExtensionBackend.goal_service_external_set_active_preserves_concurrent_usage ();
    ExtGoalTestsGoalExtensionBackend.thread_stop_unregisters_goal_runtime_from_service ();
    ExtGoalTestsGoalExtensionBackend.thread_resume_rehydrates_active_goal_idle_accounting ();
    ExtGoalTestsGoalExtensionBackend.goal_service_sets_gets_and_clears_thread_goal ();
    ExtGoalTestsGoalExtensionBackend.goal_service_enforces_maximum_token_budget_on_creation_and_updates ();
    ExtGoalTestsGoalExtensionBackend.installed_tools ();
    ExtGoalTestsGoalExtensionBackend.installed_tools_with_start ();
    ExtGoalTestsGoalExtensionBackend.spawn_child ();
    ExtGoalTestsGoalExtensionBackend.spawn_child_with_source ();
    ExtGoalTestsGoalExtensionBackend.start_turn_with_mode ();
    ExtGoalTestsGoalExtensionBackend.stop_turn ();
    ExtGoalTestsGoalExtensionBackend.record_token_usage_with_last ();
    ExtGoalTestsGoalExtensionBackend.resume_thread ();
    ExtGoalTestsGoalExtensionBackend.stop_thread ();
    ExtGoalTestsGoalExtensionBackend.notify_tool_finish_with_outcome ();
    ExtGoalTestsGoalExtensionBackend.notify_turn_error ();
    ExtGoalTestsGoalExtensionBackend.tool_by_name ();
    ExtGoalTestsGoalExtensionBackend.test_runtime ();
    ExtGoalTestsGoalExtensionBackend.test_thread_id ();
    ExtGoalTestsGoalExtensionBackend.seed_thread_metadata ();
    ExtGoalTestsGoalExtensionBackend.goal_events ();
    ExtGoalTestsGoalExtensionBackend.emit_warning ();
    ExtGoalTestsGoalExtensionBackend.default_collaboration_mode ();
    ExtGoalTestsGoalExtensionBackend.input_token_usage ();
    ExtGoalTestsGoalExtensionBackend.protocol_status ();
    ExtGoalTestsSteering.enabled_checklist_preserves_the_original_continuation_prompt ();
    ExtGoalTestsSteering.disabled_checklist_preserves_goal_text_that_mentions_the_tool ();
    ExtGoalTestsSteering.test_goal () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
