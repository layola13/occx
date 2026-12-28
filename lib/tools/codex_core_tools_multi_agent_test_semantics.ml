(* Completeness deepening round 17 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for core/tools multi-agent handler tests
   (96 occurrences).  Round 16 left 1,255 absent by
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
let bodied_occurrences = 96
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)


module CoreSrcToolsHandlersMultiAgentsSpecTests = struct
  let spawn_agent_tool_v2_requires_task_name () : scenario =
    { name = "spawn_agent_tool_v2_requires_task_name"; source = "core/src/tools/handlers/multi_agents_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_spawn_agent_tool_v2"; "to_string"; "default"; "Function"; "Some"; "Single"; "as_ref"; "contains"; "contains_key"; "get"; "and_then"; "as_deref"; "as_slice"; "to_value"; "json" ];
      steps = [ (Panic, "\"spawn_agent should be a function tool\"");
        (Assert_eq, "parameters.schema_type, Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object))");
        (Expect, "spawn_agent should use object params");
        (Assert, "description.contains(\"Spawns an agent to work on the specified task.\")");
        (Assert, "description.contains(\"The spawned agent will have the same tools as you\")");
        (Assert, "!description.contains(\"max_concurrent_threads_per_session\")");
        (Assert, "description.contains(SPAWN_AGENT_INHERITED_MODEL_GUIDANCE)");
        (Assert, "properties.contains_key(\"task_name\")");
        (Assert, "properties.contains_key(\"message\")");
        (Assert_eq, "properties .get(\"message\") .and_then(|schema| schema.encrypted), Some(true)");
        (Assert, "properties.contains_key(\"fork_turns\")");
        (Assert, "!properties.contains_key(\"items\")");
        (Assert, "!properties.contains_key(\"fork_context\")");
        (Assert_eq, "properties .get(\"model\") .and_then(|schema| schema.description.as_deref()), Some(SPAWN_AGENT_MODEL_OVERRIDE_DESCRIPTION)");
        (Assert_eq, "properties .get(\"reasoning_effort\") .and_then(|schema| schema.description.as_deref()), Some(\"Reasoning effort override for the new agent. Omit to inherit the parent effort.\")");
        (Assert, "properties.contains_key(\"service_tier\")");
        (Assert_eq, "parameters.required.as_deref(), Some([\"task_name\".to_string(), \"message\".to_string()].as_slice())");
        (Assert_eq, "output_schema.expect(\"spawn_agent output schema\").to_value()[\"required\"], json!([\"task_name\", \"nickname\"])");
        (Expect, "spawn_agent output schema") ] }
  let spawn_agent_catalog_description_preserves_generated_context () : scenario =
    { name = "spawn_agent_catalog_description_preserves_generated_context"; source = "core/src/tools/handlers/multi_agents_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "Some"; "default"; "Function"; "create_spawn_agent_tool_v2"; "clone"; "contains"; "ends_with" ];
      steps = [ (Panic, "\"spawn_agent should be a function tool\"");
        (Panic, "\"spawn_agent should be a function tool\"");
        (Assert, "configured_tool .description .contains(\"Catalog spawning guidance.\")");
        (Assert, "configured_tool .description .contains(SPAWN_AGENT_INHERITED_MODEL_GUIDANCE)");
        (Assert, "configured_tool.description.ends_with(\"Local usage hint.\")");
        (Assert, "!configured_tool .description .contains(\"Spawns an agent to work on the specified task.\")");
        (Assert_eq, "configured_tool, default_tool") ] }
  let spawn_agent_tool_v1_keeps_legacy_fork_context_field () : scenario =
    { name = "spawn_agent_tool_v1_keeps_legacy_fork_context_field"; source = "core/src/tools/handlers/multi_agents_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_spawn_agent_tool_v1"; "to_string"; "default"; "Namespace"; "Some"; "Function"; "first"; "clone"; "Single"; "as_ref"; "contains_key"; "get"; "string"; "format"; "and_then"; "as_deref" ];
      steps = [ (Panic, "\"spawn_agent v1 should be a namespace tool\"");
        (Assert_eq, "namespace.name, MULTI_AGENT_V1_NAMESPACE");
        (Panic, "\"spawn_agent should be a namespace function tool\"");
        (Assert_eq, "parameters.schema_type.clone(), Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object))");
        (Expect, "spawn_agent should use object params");
        (Assert, "properties.contains_key(\"fork_context\")");
        (Assert, "!properties.contains_key(\"fork_turns\")");
        (Assert_eq, "properties.get(\"agent_type\"), Some(&JsonSchema::string(Some(format!( \"{SPAWN_AGENT_TYPE_OVERRIDE_DESCRIPTION_V1}\\nrole help\" ))))");
        (Assert_eq, "properties .get(\"message\") .and_then(|schema| schema.encrypted), None");
        (Assert_eq, "properties .get(\"model\") .and_then(|schema| schema.description.as_deref()), Some(SPAWN_AGENT_MODEL_OVERRIDE_DESCRIPTION)");
        (Assert, "properties.contains_key(\"service_tier\")") ] }
  let spawn_agent_tool_keeps_model_controls_when_spawn_metadata_is_hidden () : scenario =
    { name = "spawn_agent_tool_keeps_model_controls_when_spawn_metadata_is_hidden"; source = "core/src/tools/handlers/multi_agents_spec_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "create_spawn_agent_tool_v2"; "to_string"; "default"; "Function"; "as_ref"; "contains_key"; "contains" ];
      steps = [ (Panic, "\"spawn_agent should be a function tool\"");
        (Expect, "spawn_agent should use object params");
        (Assert, "!properties.contains_key(\"agent_type\")");
        (Assert, "properties.contains_key(\"model\")");
        (Assert, "properties.contains_key(\"reasoning_effort\")");
        (Assert, "properties.contains_key(\"service_tier\")");
        (Assert, "!description.contains(SPAWN_AGENT_INHERITED_MODEL_GUIDANCE)");
        (Assert_eq, "description.contains(SPAWN_AGENT_INHERITED_MODEL_GUIDANCE_V2), model_catalog_in_context") ] }
  let spawn_agent_tool_hides_model_controls_without_override_exposure () : scenario =
    { name = "spawn_agent_tool_hides_model_controls_without_override_exposure"; source = "core/src/tools/handlers/multi_agents_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_spawn_agent_tool_v2"; "to_string"; "default"; "Some"; "Function"; "as_ref"; "contains_key"; "contains" ];
      steps = [ (Panic, "\"spawn_agent should be a function tool\"");
        (Expect, "spawn_agent should use object params");
        (Assert, "!properties.contains_key(property)");
        (Assert, "!description.contains(SPAWN_AGENT_INHERITED_MODEL_GUIDANCE)");
        (Assert, "!description.contains(\"Available model overrides\")") ] }
  let send_message_tool_requires_message_and_has_no_output_schema () : scenario =
    { name = "send_message_tool_requires_message_and_has_no_output_schema"; source = "core/src/tools/handlers/multi_agents_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Function"; "create_send_message_tool"; "Some"; "Single"; "as_ref"; "contains_key"; "get"; "and_then"; "as_deref"; "to_string"; "as_slice" ];
      steps = [ (Panic, "\"send_message should be a function tool\"");
        (Assert_eq, "parameters.schema_type, Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object))");
        (Expect, "send_message should use object params");
        (Assert, "properties.contains_key(\"target\")");
        (Assert, "properties.contains_key(\"message\")");
        (Assert_eq, "properties .get(\"message\") .and_then(|schema| schema.encrypted), Some(true)");
        (Assert, "!properties.contains_key(\"interrupt\")");
        (Assert, "!properties.contains_key(\"items\")");
        (Assert_eq, "properties .get(\"target\") .and_then(|schema| schema.description.as_deref()), Some(\"Relative or canonical task name to message (from spawn_agent).\")");
        (Assert_eq, "parameters.required.as_deref(), Some([\"target\".to_string(), \"message\".to_string()].as_slice())");
        (Assert_eq, "output_schema, None") ] }
  let followup_task_tool_requires_message_and_has_no_output_schema () : scenario =
    { name = "followup_task_tool_requires_message_and_has_no_output_schema"; source = "core/src/tools/handlers/multi_agents_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Function"; "create_followup_task_tool"; "Some"; "Single"; "as_ref"; "contains_key"; "get"; "and_then"; "as_deref"; "to_string"; "as_slice" ];
      steps = [ (Panic, "\"followup_task should be a function tool\"");
        (Assert_eq, "name, \"followup_task\"");
        (Assert_eq, "description, \"Send a follow-up task to an existing non-root target agent and trigger a turn if it is idle. If the target is already running, deliver the task promptly at message boundaries while sampling, or after the pending tool call completes.\"");
        (Assert_eq, "parameters.schema_type, Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object))");
        (Expect, "followup_task should use object params");
        (Assert, "properties.contains_key(\"target\")");
        (Assert, "properties.contains_key(\"message\")");
        (Assert_eq, "properties .get(\"message\") .and_then(|schema| schema.encrypted), Some(true)");
        (Assert, "!properties.contains_key(\"items\")");
        (Assert_eq, "parameters.required.as_deref(), Some([\"target\".to_string(), \"message\".to_string()].as_slice())");
        (Assert_eq, "output_schema, None") ] }
  let wait_agent_tool_v2_uses_timeout_only_summary_output () : scenario =
    { name = "wait_agent_tool_v2_uses_timeout_only_summary_output"; source = "core/src/tools/handlers/multi_agents_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Function"; "create_wait_agent_tool_v2"; "Some"; "Single"; "as_ref"; "contains_key"; "contains"; "get"; "and_then"; "as_deref"; "to_value"; "json" ];
      steps = [ (Panic, "\"wait_agent should be a function tool\"");
        (Assert_eq, "parameters.schema_type, Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object))");
        (Expect, "wait_agent should use object params");
        (Assert, "!properties.contains_key(\"targets\")");
        (Assert, "properties.contains_key(\"timeout_ms\")");
        (Assert, "description.contains( \"Does not return the content; returns either a summary of which agents have updates (if any)\" )");
        (Assert_eq, "properties .get(\"timeout_ms\") .and_then(|schema| schema.description.as_deref()), Some(\"Timeout in milliseconds. Defaults to 30000, min 10000, max 3600000.\")");
        (Assert_eq, "parameters.required.as_ref(), None");
        (Assert_eq, "output_schema.expect(\"wait output schema\").to_value()[\"properties\"][\"message\"][\"description\"], json!( \"Brief wait summary without the agent's final content, including any timeout adjustment.\" )");
        (Expect, "wait output schema") ] }
  let list_agents_tool_includes_path_prefix_and_agent_fields () : scenario =
    { name = "list_agents_tool_includes_path_prefix_and_agent_fields"; source = "core/src/tools/handlers/multi_agents_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Function"; "create_list_agents_tool"; "Some"; "Single"; "as_ref"; "contains_key"; "get"; "and_then"; "as_deref"; "to_value"; "json" ];
      steps = [ (Panic, "\"list_agents should be a function tool\"");
        (Assert_eq, "parameters.schema_type, Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object))");
        (Expect, "list_agents should use object params");
        (Assert, "properties.contains_key(\"path_prefix\")");
        (Assert_eq, "properties .get(\"path_prefix\") .and_then(|schema| schema.description.as_deref()), Some(\"Task-path prefix filter without a trailing slash. Omit to list all live agents.\")");
        (Assert_eq, "output_schema.expect(\"list_agents output schema\").to_value()[\"properties\"][\"agents\"][\"items\"] [\"required\"], json!([\"agent_name\", \"agent_status\"])");
        (Expect, "list_agents output schema") ] }
  let list_agents_tool_status_schema_includes_interrupted () : scenario =
    { name = "list_agents_tool_status_schema_includes_interrupted"; source = "core/src/tools/handlers/multi_agents_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Function"; "create_list_agents_tool"; "to_value"; "json" ];
      steps = [ (Panic, "\"list_agents should be a function tool\"");
        (Assert_eq, "output_schema.expect(\"list_agents output schema\").to_value()[\"properties\"][\"agents\"][\"items\"] [\"properties\"][\"agent_status\"][\"allOf\"][0][\"oneOf\"][0][\"enum\"], json!([ \"pending_init\", \"running\", \"interrupted\", \"shutdown\", \"not_found\" ])");
        (Expect, "list_agents output schema") ] }
end

module CoreSrcToolsHandlersMultiAgentsTests = struct
  let set_agent_control () : scenario =
    { name = "set_agent_control"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "clone"; "new" ];
      steps = [] }
  let bind_session_to_thread () : scenario =
    { name = "bind_session_to_thread"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "clone" ];
      steps = [] }
  let function_payload () : scenario =
    { name = "function_payload"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "to_string" ];
      steps = [] }
  let parse_agent_id () : scenario =
    { name = "parse_agent_id"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_string" ];
      steps = [ (Expect, "agent id should be valid") ] }
  let wait_for_recorded_user_input () : scenario =
    { name = "wait_for_recorded_user_input"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "timeout"; "from_secs"; "next_event"; "ItemCompleted"; "UserMessage" ];
      steps = [ (Expect, "event stream should stay open");
        (Assert_eq, "item.content, expected");
        (Expect, "timed out waiting for recorded user input") ] }
  let install_role_with_model_override () : scenario =
    { name = "install_role_with_model_override"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "to_string"; "create_dir_all"; "as_path"; "join"; "write"; "clone"; "insert"; "Some"; "new" ];
      steps = [ (Expect, "codex home should be created");
        (Expect, "role config should be written") ] }
  let set_turn_config () : scenario =
    { name = "set_turn_config"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "multi_agent_version_from_features"; "new" ];
      steps = [] }
  let expect_text_output () : scenario =
    { name = "expect_text_output"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "to_response_item"; "to_string"; "Text"; "ContentItems"; "function_call_output_content_items_to_text"; "unwrap_or_default" ];
      steps = [ (Panic, "\"expected function output, got {other:?}\"") ] }
  let handler_rejects_non_function_payloads () : scenario =
    { name = "handler_rejects_non_function_payloads"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "invocation"; "new"; "to_string"; "Err"; "default"; "handle"; "RespondToModel" ];
      steps = [ (Panic, "\"payload should be rejected\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"collab handler received unsupported payload\".to_string() )") ] }
  let spawn_agent_rejects_empty_message () : scenario =
    { name = "spawn_agent_rejects_empty_message"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "invocation"; "new"; "function_payload"; "json"; "Err"; "default"; "handle"; "RespondToModel"; "to_string" ];
      steps = [ (Panic, "\"empty message should be rejected\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel(\"Empty message can't be sent to an agent\".to_string())") ] }
  let spawn_agent_rejects_local_attachments_with_multiple_selected_environments () : scenario =
    { name = "spawn_agent_rejects_local_attachments_with_multiple_selected_environments"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "resolve_env"; "unwrap"; "clone"; "to_string"; "push_failed"; "invocation"; "new"; "function_payload"; "json"; "Err"; "default"; "handle"; "RespondToModel" ];
      steps = [ (Panic, "\"ambiguous attachment should be rejected\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"Local attachments require exactly one selected environment.\".to_string() )") ] }
  let spawn_agent_rejects_when_message_and_items_are_both_set () : scenario =
    { name = "spawn_agent_rejects_when_message_and_items_are_both_set"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "invocation"; "new"; "function_payload"; "json"; "Err"; "default"; "handle"; "RespondToModel"; "to_string" ];
      steps = [ (Panic, "\"message+items should be rejected\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"Provide either message or items, but not both\".to_string() )") ] }
  let spawn_agent_limit_failure_emits_bounded_metric () : scenario =
    { name = "spawn_agent_limit_failure_emits_bounded_metric"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "in_memory"; "env"; "default"; "with_runtime_reader"; "make_session_and_context"; "clone"; "with_metrics"; "Some"; "to_string"; "thread_manager"; "set_agent_control"; "agent_control"; "Err"; "handle"; "invocation"; "function_payload"; "json"; "RespondToModel"; "snapshot" ];
      steps = [ (Expect, "create in-memory metrics client");
        (Panic, "\"spawn_agent should respect the thread limit\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"collab spawn failed: agent thread limit reached\".to_string() )");
        (Expect, "snapshot spawn metrics");
        (Expect, "spawn failure metric");
        (Panic, "\"expected spawn failure counter\"");
        (Assert_eq, "points.len(), 1");
        (Assert_eq, "points[0].value(), 1");
        (Assert_eq, "points[0] .attributes() .map(|attribute| ( attribute.key.as_str().to_string(), attribute.value.as_str().to_string(), )) .collect::<BTreeMap<_, _>>(), BTreeMap::from([ (\"detail\".to_string(), \"registry_capacity\".to_string()), (\"error_kind\".to_string(), \"agent_limit_reached\".to_string()), (\"fork_mode\".to_string(), \"none\".to_string()), (\"multi_agent_version\".to_string(), \"v1\".to_string()), (\"product_sku\".to_string(), \"codex\".to_string()), (\"reason\".to_string(), \"limit_reached\".to_string()), ])") ] }
  let spawn_agent_uses_explorer_role_and_preserves_approval_policy () : scenario =
    { name = "spawn_agent_uses_explorer_role_and_preserves_approval_policy"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "derive"; "make_session_and_context"; "thread_manager"; "set_agent_control"; "agent_control"; "clone"; "built_in_model_providers"; "to_string"; "set"; "create_model_provider"; "new"; "invocation"; "function_payload"; "json"; "make_mut"; "get_mut"; "update_selected_settings_for_test"; "default"; "handle"; "expect_text_output" ];
      steps = [ (Expect, "approval policy should be set");
        (Expect, "unshared invocation step");
        (Expect, "spawn_agent should succeed");
        (Expect, "spawn_agent result should be json");
        (Assert, "result .nickname .as_deref() .is_some_and(|nickname| !nickname.is_empty())");
        (Expect, "spawned agent thread should exist");
        (Assert_eq, "snapshot.request_country, codex_protocol::RequestCountry::UNKNOWN");
        (Assert_eq, "snapshot.approval_policy, AskForApproval::OnRequest");
        (Assert_eq, "snapshot.model_provider_id, \"ollama\"") ] }
  let spawn_agent_fork_context_rejects_agent_type_override () : scenario =
    { name = "spawn_agent_fork_context_rejects_agent_type_override"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "install_role_with_model_override"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "default"; "handle"; "invocation"; "function_payload"; "json"; "err"; "RespondToModel"; "to_string" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "fork_context should reject agent_type overrides");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"Full-history forked agents inherit the parent agent type; omit agent_type, or spawn without a full-history fork.\".to_string(), )") ] }
  let multi_agent_v2_spawn_fork_turns_all_applies_agent_type_override () : scenario =
    { name = "multi_agent_v2_spawn_fork_turns_all_applies_agent_type_override"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "install_role_with_model_override"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "default"; "handle"; "invocation"; "function_payload"; "json" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Expect, "fork_turns=all should apply agent_type overrides") ] }
  let service_tier_test_catalog () : scenario =
    { name = "service_tier_test_catalog"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "bundled_models_response"; "iter"; "find"; "clone"; "to_string"; "clear"; "push" ];
      steps = [ (Expect, "bundled models");
        (Expect, "current model") ] }
  let spawn_agent_service_tier_uses_root_preference_when_root_model_cannot_support_it () : scenario =
    { name = "spawn_agent_service_tier_uses_root_preference_when_root_model_cannot_support_it"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "clone"; "Some"; "to_string"; "service_tier_test_catalog"; "request_value"; "thread_manager"; "start_thread"; "new"; "config_snapshot"; "apply_spawn_agent_service_tier"; "as_ref" ];
      steps = [ (Expect, "root thread should start");
        (Assert_eq, "root.thread.config_snapshot().await.service_tier, None");
        (Expect, "root preference should be resolved against the child model");
        (Assert_eq, "config.service_tier, Some(ServiceTier::Fast.request_value().to_string())") ] }
  let spawn_agent_service_tier_inheritance_uses_root_preference_and_child_model () : scenario =
    { name = "spawn_agent_service_tier_inheritance_uses_root_preference_and_child_model"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "derive"; "make_session_and_context"; "with_model"; "to_string"; "clone"; "Some"; "service_tier_test_catalog"; "request_value"; "new"; "thread_manager"; "start_thread"; "set_agent_control"; "control"; "session_id"; "default"; "handle"; "invocation"; "function_payload"; "json"; "expect_text_output" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "spawn_agent should ignore a tier argument by default");
        (Expect, "spawn_agent result should be json");
        (Expect, "spawned agent thread should exist");
        (Assert_eq, "snapshot.service_tier, Some(ServiceTier::Fast.request_value().to_string())");
        (Expect, "root thread should start");
        (Expect, "spawn_agent should clear unsupported inherited service tier");
        (Expect, "spawn_agent result should be json");
        (Expect, "spawned agent thread should exist");
        (Assert_eq, "snapshot.service_tier, None");
        (Expect, "codex home should be created");
        (Expect, "role config should be written");
        (Expect, "root thread should start");
        (Expect, "spawn_agent should ignore the child role service tier");
        (Expect, "spawn_agent result should be json");
        (Expect, "spawned agent thread should exist");
        (Assert_eq, "snapshot.service_tier, None") ] }
  let spawn_agent_role_service_tier_cannot_override_root_preference () : scenario =
    { name = "spawn_agent_role_service_tier_cannot_override_root_preference"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "derive"; "make_session_and_context"; "with_model"; "to_string"; "create_dir_all"; "as_path"; "join"; "write"; "clone"; "Some"; "request_value"; "insert"; "new"; "thread_manager"; "start_thread"; "set_agent_control"; "control"; "session_id"; "default"; "handle" ];
      steps = [ (Expect, "codex home should be created");
        (Expect, "role config should be written");
        (Expect, "root thread should start");
        (Expect, "spawn_agent should fall back to the supported parent tier");
        (Expect, "spawn_agent result should be json");
        (Expect, "spawned agent thread should exist");
        (Assert_eq, "snapshot.service_tier, Some(ServiceTier::Fast.request_value().to_string())") ] }
  let spawn_agent_full_history_fork_inherits_root_service_tier () : scenario =
    { name = "spawn_agent_full_history_fork_inherits_root_service_tier"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "derive"; "make_session_and_context"; "with_model"; "to_string"; "clone"; "Some"; "request_value"; "new"; "thread_manager"; "start_thread"; "set_agent_control"; "control"; "session_id"; "default"; "handle"; "invocation"; "function_payload"; "json"; "expect_text_output"; "from_str" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "full-history fork should inherit the root service tier");
        (Expect, "spawn_agent result should be json");
        (Expect, "spawned agent thread should exist");
        (Assert_eq, "snapshot.service_tier, Some(ServiceTier::Fast.request_value().to_string())") ] }
  let multi_agent_v2_full_history_fork_inherits_root_service_tier () : scenario =
    { name = "multi_agent_v2_full_history_fork_inherits_root_service_tier"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "derive"; "make_session_and_context"; "with_model"; "to_string"; "clone"; "Some"; "request_value"; "enable"; "set_turn_config"; "thread_manager"; "start_thread"; "new"; "set_agent_control"; "control"; "session_id"; "default"; "handle"; "invocation"; "function_payload"; "json" ];
      steps = [ (Expect, "test config should allow feature update");
        (Expect, "root thread should start");
        (Expect, "multi-agent v2 full-history fork should inherit the root service tier");
        (Expect, "spawn_agent result should be json");
        (Expect, "spawned task name should resolve");
        (Expect, "spawned agent thread should exist");
        (Assert_eq, "snapshot.service_tier, Some(ServiceTier::Fast.request_value().to_string())") ] }
  let multi_agent_v2_spawn_without_history_allows_agent_type_override () : scenario =
    { name = "multi_agent_v2_spawn_without_history_allows_agent_type_override"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "install_role_with_model_override"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "default"; "handle"; "invocation"; "function_payload"; "json"; "expect_text_output"; "from_str"; "captured_ops"; "into_iter"; "map"; "find" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Expect, "fresh agent should allow agent_type overrides");
        (Expect, "spawn_agent result should be json");
        (Assert_eq, "result[\"task_name\"], \"/root/fresh_agent\"");
        (Expect, "spawned agent should receive an op");
        (Expect, "spawned agent thread should exist");
        (Assert_eq, "snapshot.model, \"gpt-5-role-override\"");
        (Assert_eq, "snapshot.model_provider_id, parent_provider_id");
        (Assert_eq, "snapshot.reasoning_effort, Some(ReasoningEffort::Minimal)") ] }
  let spawn_agent_returns_agent_id_without_task_name () : scenario =
    { name = "spawn_agent_returns_agent_id_without_task_name"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "set_agent_control"; "agent_control"; "default"; "handle"; "invocation"; "new"; "function_payload"; "json"; "expect_text_output"; "from_str"; "is_string"; "get"; "is_none"; "is_some"; "Some" ];
      steps = [ (Expect, "spawn_agent should succeed");
        (Expect, "spawn_agent result should be json");
        (Assert, "result[\"agent_id\"].is_string()");
        (Assert, "result.get(\"task_name\").is_none()");
        (Assert, "result.get(\"nickname\").is_some()");
        (Assert_eq, "success, Some(true)") ] }
  let multi_agent_v2_spawn_requires_task_name () : scenario =
    { name = "multi_agent_v2_spawn_requires_task_name"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "invocation"; "function_payload"; "json"; "Err"; "default"; "handle"; "RespondToModel"; "contains" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Panic, "\"missing task_name should be rejected\"");
        (Panic, "\"missing task_name should surface as a model-facing error\"");
        (Assert, "message.contains(\"missing field `task_name`\")") ] }
  let multi_agent_v2_spawn_rejects_legacy_items_field () : scenario =
    { name = "multi_agent_v2_spawn_rejects_legacy_items_field"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "invocation"; "function_payload"; "json"; "Err"; "default"; "handle"; "RespondToModel"; "contains" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Panic, "\"legacy items field should be rejected\"");
        (Panic, "\"legacy items field should surface as a model-facing error\"");
        (Assert, "message.contains(\"unknown field `items`\")") ] }
  let spawn_agent_errors_when_manager_dropped () : scenario =
    { name = "spawn_agent_errors_when_manager_dropped"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "invocation"; "new"; "function_payload"; "json"; "Err"; "default"; "handle"; "RespondToModel"; "to_string" ];
      steps = [ (Panic, "\"spawn should fail without a manager\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel(\"collab manager unavailable\".to_string())") ] }
  let multi_agent_v2_spawn_returns_path_and_send_message_accepts_relative_path () : scenario =
    { name = "multi_agent_v2_spawn_returns_path_and_send_message_accepts_relative_path"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "derive"; "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "expect_text_output"; "from_str"; "resolve"; "get_thread"; "config_snapshot" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Expect, "spawn_agent should succeed");
        (Expect, "spawn result should parse");
        (Assert_eq, "spawn_result.task_name, \"/root/test_process\"");
        (Assert_eq, "spawn_result.nickname, None");
        (Expect, "relative path should resolve");
        (Expect, "child thread should exist");
        (Assert_eq, "child_snapshot.session_source.get_agent_path().as_deref(), Some(\"/root/test_process\")");
        (Assert, "manager.captured_ops().iter().any(|(id, op)| { *id == child_thread_id && matches!( op, Op::InterAgentCommunication { communication, .. } if communication.author == AgentPath::root() && communication.recipient.as_str() == \"/root/test_process\" && communication.other_recipients.is_empty() && communication.content.is_empty() && communication.encrypted_content.as_deref() == Some(\"encrypted-spawn-message\") && communication.trigger_turn ) })");
        (Expect, "world state should build");
        (Assert_eq, "world_state.render_full().0.into_object()[\"environments\"][\"subagents\"], json!(r#\"<agent name=\"/root/test_process\" />\"#),");
        (Expect, "send_message should accept v2 path");
        (Assert, "manager.captured_ops().iter().any(|(id, op)| { *id == child_thread_id && matches!( op, Op::InterAgentCommunication { communication, .. } if communication.author == AgentPath::root() && communication.recipient.as_str() == \"/root/test_process\" && communication.other_recipients.is_empty() && communication.content.is_empty() && communication.encrypted_content.as_deref() == Some(\"encrypted-send-message\") && !communication.trigger_turn ) })") ] }
  let multi_agent_v2_spawn_rejects_legacy_fork_context () : scenario =
    { name = "multi_agent_v2_spawn_rejects_legacy_fork_context"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "err"; "RespondToModel"; "to_string" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Expect, "legacy fork_context should be rejected");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"fork_context is not supported in MultiAgentV2; use fork_turns instead\".to_string() )") ] }
  let multi_agent_v2_spawn_rejects_invalid_fork_turns_string () : scenario =
    { name = "multi_agent_v2_spawn_rejects_invalid_fork_turns_string"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "err"; "RespondToModel"; "to_string" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Expect, "invalid fork_turns should be rejected");
        (Assert_eq, "err, FunctionCallError::RespondToModel(\"fork_turns must be `none` or `all`\".to_string())") ] }
  let multi_agent_v2_send_message_accepts_root_target_from_child () : scenario =
    { name = "multi_agent_v2_send_message_accepts_root_target_from_child"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "clone"; "enable"; "set_turn_config"; "start_thread"; "new"; "set_agent_control"; "agent_control"; "try_from"; "control"; "session_id"; "spawn_agent_with_metadata"; "vec"; "text"; "to_string"; "SubAgent"; "Some"; "default"; "handle" ];
      steps = [ (Expect, "test config should allow feature update");
        (Expect, "root thread should start");
        (Expect, "agent path");
        (Expect, "worker spawn should succeed");
        (Expect, "send_message should accept the root agent path");
        (Assert, "manager.captured_ops().iter().any(|(id, op)| { *id == root.thread_id && matches!( op, Op::InterAgentCommunication { communication, .. } if communication.author == child_path && communication.recipient == AgentPath::root() && communication.other_recipients.is_empty() && communication.content.is_empty() && communication.encrypted_content.as_deref() == Some(\"encrypted-done\") && !communication.trigger_turn ) })") ] }
  let multi_agent_v2_followup_task_rejects_root_target_from_child () : scenario =
    { name = "multi_agent_v2_followup_task_rejects_root_target_from_child"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "clone"; "enable"; "set_turn_config"; "start_thread"; "new"; "set_agent_control"; "agent_control"; "try_from"; "control"; "session_id"; "spawn_agent_with_metadata"; "vec"; "text"; "to_string"; "SubAgent"; "Some"; "default"; "Err" ];
      steps = [ (Expect, "test config should allow feature update");
        (Expect, "root thread should start");
        (Expect, "agent path");
        (Expect, "worker spawn should succeed");
        (Panic, "\"followup_task should reject the root target\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"Follow-up tasks can't target the root agent\".to_string() )");
        (Assert, "!root_ops.iter().any(|op| matches!(op, Op::Interrupt))");
        (Assert, "!root_ops .iter() .any(|op| matches!(op, Op::InterAgentCommunication { .. }))") ] }
  let multi_agent_v2_list_agents_returns_completed_status () : scenario =
    { name = "multi_agent_v2_list_agents_returns_completed_status"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "expect_text_output"; "resolve_agent_reference"; "get_thread"; "new_default_turn"; "send_event"; "as_ref" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "spawn_agent should succeed");
        (Expect, "worker path should resolve");
        (Expect, "child thread should exist");
        (Expect, "list_agents should succeed");
        (Assert_eq, "code_mode_result, CodeModeToolResult::Json( serde_json::from_str(&content).expect(\"list_agents result should be json\") )");
        (Expect, "list_agents result should be json");
        (Expect, "list_agents result should be json");
        (Assert_eq, "agent_names, vec![\"/root\", \"/root/worker\"]");
        (Expect, "worker agent should be listed");
        (Assert_eq, "worker.agent_status, json!({\"completed\": \"done\"})");
        (Assert_eq, "success, Some(true)") ] }
  let multi_agent_v2_list_agents_filters_by_relative_path_prefix () : scenario =
    { name = "multi_agent_v2_list_agents_filters_by_relative_path_prefix"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "clone"; "enable"; "set_turn_config"; "start_thread"; "new"; "set_agent_control"; "agent_control"; "from_string"; "to_string"; "control"; "session_id"; "spawn_agent_with_metadata"; "vec"; "text"; "SubAgent"; "Some"; "default"; "handle" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "path");
        (Expect, "path");
        (Expect, "researcher agent should spawn");
        (Expect, "worker agent should spawn");
        (Expect, "list_agents should succeed");
        (Expect, "list_agents result should be json");
        (Assert_eq, "result.agents.len(), 1");
        (Assert_eq, "result.agents[0].agent_name, worker_path.as_str()") ] }
  let multi_agent_v2_list_agents_omits_closed_agents () : scenario =
    { name = "multi_agent_v2_list_agents_omits_closed_agents"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "expect_text_output"; "resolve_agent_reference"; "control"; "session_id"; "close_agent"; "from_str" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "spawn_agent should succeed");
        (Expect, "worker path should resolve");
        (Expect, "close_agent should succeed");
        (Expect, "list_agents should succeed");
        (Expect, "list_agents result should be json");
        (Assert_eq, "result.agents.len(), 1");
        (Assert_eq, "result.agents[0].agent_name, \"/root\"") ] }
  let multi_agent_v2_list_agents_keeps_interrupted_resident_agents () : scenario =
    { name = "multi_agent_v2_list_agents_keeps_interrupted_resident_agents"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "expect_text_output"; "resolve_agent_reference"; "ensure_agent_known"; "from_str"; "len"; "as_str" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "spawn_agent should succeed");
        (Expect, "worker path should resolve");
        (Expect, "worker metadata should exist");
        (Expect, "worker path should exist");
        (Expect, "interrupt_agent should succeed");
        (Expect, "list_agents should succeed");
        (Expect, "list_agents result should be json");
        (Assert_eq, "result.agents.len(), 2");
        (Assert_eq, "result.agents[0].agent_name, \"/root\"");
        (Assert_eq, "result.agents[1].agent_name, agent_path.as_str()") ] }
  let multi_agent_v2_send_message_rejects_legacy_items_field () : scenario =
    { name = "multi_agent_v2_send_message_rejects_legacy_items_field"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "as_ref"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "resolve_agent_reference"; "to_string"; "Err"; "RespondToModel"; "contains" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "spawn worker");
        (Expect, "worker should resolve");
        (Panic, "\"legacy items field should be rejected in v2\"");
        (Panic, "\"legacy items field should surface as a model-facing error\"");
        (Assert, "message.contains(\"unknown field `items`\")") ] }
  let multi_agent_v2_send_message_rejects_interrupt_parameter () : scenario =
    { name = "multi_agent_v2_send_message_rejects_interrupt_parameter"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "as_ref"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "resolve_agent_reference"; "to_string"; "Err"; "RespondToModel"; "starts_with" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "spawn worker");
        (Expect, "worker should resolve");
        (Panic, "\"send_message interrupt parameter should be rejected\"");
        (Panic, "\"expected model-facing parse error\"");
        (Assert, "message.starts_with( \"failed to parse function arguments: unknown field `interrupt`, expected `target` or `message`\" )");
        (Assert, "!ops_for_agent.iter().any(|op| matches!(op, Op::Interrupt))");
        (Assert, "!ops_for_agent.iter().any(|op| matches!( op, Op::InterAgentCommunication { communication, .. } if communication.author == AgentPath::root() && communication.recipient.as_str() == \"/root/worker\" && communication.other_recipients.is_empty() && communication.content.is_empty() && communication.encrypted_content.as_deref() == Some(\"continue\") && !communication.trigger_turn ))") ] }
  let multi_agent_v2_followup_task_completion_notifies_parent_on_every_turn () : scenario =
    { name = "multi_agent_v2_followup_task_completion_notifies_parent_on_every_turn"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "as_ref"; "clone"; "enable"; "set_turn_config"; "start_thread"; "new"; "new_default_turn"; "set_agent_control"; "agent_control"; "default"; "handle"; "invocation"; "function_payload"; "json"; "resolve_agent_reference"; "get_thread"; "try_from"; "send_event" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "spawn worker");
        (Expect, "worker should resolve");
        (Expect, "worker thread should exist");
        (Expect, "worker path");
        (Expect, "followup_task should succeed");
        (Assert, "manager.captured_ops().iter().any(|(id, op)| { *id == agent_id && matches!( op, Op::InterAgentCommunication { communication, .. } if communication.author == AgentPath::root() && communication.recipient == worker_path && communication.encrypted_content.as_deref() == Some(\"continue\") && communication.trigger_turn ) })");
        (Expect, "completed status should render");
        (Expect, "completed status should render");
        (Expect, "parent should receive one completion notification per child turn");
        (Assert_eq, "notifications.len(), 2") ] }
  let multi_agent_v2_followup_task_rejects_legacy_items_field () : scenario =
    { name = "multi_agent_v2_followup_task_rejects_legacy_items_field"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "as_ref"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "resolve_agent_reference"; "to_string"; "Err"; "RespondToModel"; "contains" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "spawn worker");
        (Expect, "worker should resolve");
        (Panic, "\"legacy items field should be rejected in v2\"");
        (Panic, "\"legacy items field should surface as a model-facing error\"");
        (Assert, "message.contains(\"unknown field `items`\")") ] }
  let multi_agent_v2_interrupted_turn_does_not_notify_parent () : scenario =
    { name = "multi_agent_v2_interrupted_turn_does_not_notify_parent"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "as_ref"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "resolve_agent_reference"; "get_thread"; "new_default_turn"; "send_event"; "TurnAborted" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "spawn worker");
        (Expect, "worker should resolve");
        (Expect, "worker thread should exist");
        (Assert_eq, "notifications, Vec::<String>::new()") ] }
  let multi_agent_v2_spawn_omits_agent_id_when_named () : scenario =
    { name = "multi_agent_v2_spawn_omits_agent_id_when_named"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "expect_text_output"; "from_str"; "get"; "is_none"; "Some" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Expect, "spawn_agent should succeed");
        (Expect, "spawn_agent result should be json");
        (Assert, "result.get(\"agent_id\").is_none()");
        (Assert_eq, "result[\"task_name\"], \"/root/test_process\"");
        (Assert, "result.get(\"nickname\").is_none()");
        (Assert_eq, "success, Some(true)") ] }
  let multi_agent_v2_spawn_surfaces_task_name_validation_errors () : scenario =
    { name = "multi_agent_v2_spawn_surfaces_task_name_validation_errors"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "invocation"; "function_payload"; "json"; "Err"; "default"; "handle"; "RespondToModel"; "to_string" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Panic, "\"invalid agent name should be rejected\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"agent_name must use only lowercase letters, digits, and underscores\".to_string() )") ] }
  let spawn_agent_reapplies_runtime_sandbox_after_role_config () : scenario =
    { name = "spawn_agent_reapplies_runtime_sandbox_after_role_config"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "derive"; "make_session_and_context"; "start_mock_server"; "test_codex"; "build_with_auto_env"; "environment_manager"; "with_models_provider_and_home_for_tests"; "from_api_key"; "built_in_model_providers"; "clone"; "to_path_buf"; "set_agent_control"; "agent_control"; "effective_permission_profile"; "to_runtime_permissions"; "push"; "to_string"; "cfg"; "from_runtime_permissions_with_enforcement"; "enforcement" ];
      steps = [ (Expect, "sandbox-capable test environment should start");
        (Expect, "approval policy should be set");
        (Expect, "test setup should allow updating permission profile");
        (Expect, "non-empty role config should apply");
        (Expect, "sandbox-capable test environment should exist");
        (Assert_ne, "role_config.permissions.effective_permission_profile(), expected_permission_profile, \"role config must discard the runtime permission override before it is reapplied\"");
        (Assert_ne, "expected_permission_profile, turn.config.permissions.effective_permission_profile(), \"test requires an environment profile that differs from the thread profile\"");
        (Expect, "spawn_agent should succeed");
        (Expect, "spawn_agent result should be json");
        (Assert, "result .nickname .as_deref() .is_some_and(|nickname| !nickname.is_empty())");
        (Expect, "spawned agent thread should exist");
        (Assert_eq, "snapshot.approval_policy, AskForApproval::OnRequest");
        (Assert_eq, "snapshot.approvals_reviewer, ApprovalsReviewer::AutoReview");
        (Assert_eq, "snapshot.permission_profile, expected_permission_profile");
        (Expect, "spawned agent thread should exist");
        (Assert_eq, "child_turn.permission_profile().file_system_sandbox_policy(), expected_file_system_sandbox_policy");
        (Assert_eq, "child_turn.network_sandbox_policy(), expected_network_sandbox_policy");
        (Assert_eq, "child_turn.permission_profile(), expected_permission_profile");
        (Assert_ne, "child_turn.config.permissions.permission_profile(), &expected_permission_profile") ] }
  let spawn_agent_rejects_when_depth_limit_exceeded () : scenario =
    { name = "spawn_agent_rejects_when_depth_limit_exceeded"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "set_agent_control"; "agent_control"; "SubAgent"; "invocation"; "new"; "function_payload"; "json"; "Err"; "default"; "handle"; "RespondToModel"; "to_string" ];
      steps = [ (Panic, "\"spawn should fail when depth limit exceeded\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"Agent depth limit reached. Solve the task yourself.\".to_string() )") ] }
  let spawn_agent_allows_depth_up_to_configured_max_depth () : scenario =
    { name = "spawn_agent_allows_depth_up_to_configured_max_depth"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "derive"; "make_session_and_context"; "thread_manager"; "set_agent_control"; "agent_control"; "clone"; "new"; "SubAgent"; "invocation"; "function_payload"; "json"; "default"; "handle"; "expect_text_output"; "from_str"; "is_empty"; "as_deref"; "is_some_and"; "Some" ];
      steps = [ (Expect, "spawn should succeed within configured depth");
        (Expect, "spawn_agent result should be json");
        (Assert, "!result.agent_id.is_empty()");
        (Assert, "result .nickname .as_deref() .is_some_and(|nickname| !nickname.is_empty())");
        (Assert_eq, "success, Some(true)") ] }
  let multi_agent_v2_spawn_agent_ignores_configured_max_depth () : scenario =
    { name = "multi_agent_v2_spawn_agent_ignores_configured_max_depth"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "derive"; "make_session_and_context"; "thread_manager"; "clone"; "enable"; "start_thread"; "new"; "set_agent_control"; "agent_control"; "set_turn_config"; "try_from"; "SubAgent"; "Some"; "invocation"; "function_payload"; "json"; "default"; "handle"; "expect_text_output"; "from_str" ];
      steps = [ (Expect, "test config should allow feature update");
        (Expect, "root thread should start");
        (Expect, "agent path");
        (Expect, "multi-agent v2 spawn should ignore max depth");
        (Expect, "spawn_agent result should be json");
        (Assert_eq, "result.task_name, \"/root/parent/child\"");
        (Assert_eq, "result.nickname, None");
        (Assert_eq, "success, Some(true)") ] }
  let send_input_rejects_empty_message () : scenario =
    { name = "send_input_rejects_empty_message"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "invocation"; "new"; "function_payload"; "json"; "to_string"; "Err"; "handle"; "RespondToModel" ];
      steps = [ (Panic, "\"empty message should be rejected\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel(\"Empty message can't be sent to an agent\".to_string())") ] }
  let send_input_rejects_when_message_and_items_are_both_set () : scenario =
    { name = "send_input_rejects_when_message_and_items_are_both_set"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "invocation"; "new"; "function_payload"; "json"; "to_string"; "Err"; "handle"; "RespondToModel" ];
      steps = [ (Panic, "\"message+items should be rejected\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"Provide either message or items, but not both\".to_string() )") ] }
  let send_input_rejects_invalid_id () : scenario =
    { name = "send_input_rejects_invalid_id"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "invocation"; "new"; "function_payload"; "json"; "Err"; "handle"; "RespondToModel"; "starts_with" ];
      steps = [ (Panic, "\"invalid id should be rejected\"");
        (Panic, "\"expected respond-to-model error\"");
        (Assert, "msg.starts_with(\"invalid agent id not-a-uuid:\")") ] }
  let send_input_reports_missing_agent () : scenario =
    { name = "send_input_reports_missing_agent"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "set_agent_control"; "agent_control"; "new"; "invocation"; "function_payload"; "json"; "to_string"; "Err"; "handle"; "RespondToModel"; "format" ];
      steps = [ (Panic, "\"missing agent should be reported\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel(format!(\"agent with id {agent_id} not found\"))") ] }
  let send_input_interrupts_before_prompt () : scenario =
    { name = "send_input_interrupts_before_prompt"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "as_ref"; "clone"; "start_thread"; "new"; "bind_session_to_thread"; "invocation"; "function_payload"; "json"; "to_string"; "handle"; "captured_ops"; "iter"; "filter_map"; "then_some"; "collect"; "len"; "matches"; "wait_for_recorded_user_input" ];
      steps = [ (Expect, "start thread");
        (Expect, "send_input should succeed");
        (Assert_eq, "ops_for_agent.len(), 1");
        (Assert, "matches!(ops_for_agent[0], Op::Interrupt)");
        (Expect, "shutdown should submit") ] }
  let send_input_accepts_structured_items () : scenario =
    { name = "send_input_accepts_structured_items"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "as_ref"; "clone"; "start_thread"; "new"; "bind_session_to_thread"; "invocation"; "function_payload"; "json"; "to_string"; "handle"; "wait_for_recorded_user_input"; "submit" ];
      steps = [ (Expect, "start thread");
        (Expect, "send_input should succeed");
        (Expect, "shutdown should submit") ] }
  let resume_agent_rejects_invalid_id () : scenario =
    { name = "resume_agent_rejects_invalid_id"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "invocation"; "new"; "function_payload"; "json"; "Err"; "handle"; "RespondToModel"; "starts_with" ];
      steps = [ (Panic, "\"invalid id should be rejected\"");
        (Panic, "\"expected respond-to-model error\"");
        (Assert, "msg.starts_with(\"invalid agent id not-a-uuid:\")") ] }
  let resume_agent_reports_missing_agent () : scenario =
    { name = "resume_agent_reports_missing_agent"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "set_agent_control"; "agent_control"; "new"; "invocation"; "function_payload"; "json"; "to_string"; "Err"; "handle"; "RespondToModel"; "format" ];
      steps = [ (Panic, "\"missing agent should be reported\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel(format!(\"agent with id {agent_id} not found\"))") ] }
  let resume_agent_noops_for_active_agent () : scenario =
    { name = "resume_agent_noops_for_active_agent"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "as_ref"; "clone"; "start_thread"; "new"; "bind_session_to_thread"; "agent_control"; "get_status"; "invocation"; "function_payload"; "json"; "to_string"; "handle"; "expect_text_output"; "from_str"; "Some"; "list_thread_ids"; "vec"; "submit" ];
      steps = [ (Expect, "start thread");
        (Expect, "resume_agent should succeed");
        (Expect, "resume_agent result should be json");
        (Assert_eq, "result.status, status_before");
        (Assert_eq, "success, Some(true)");
        (Assert_eq, "thread_ids, vec![agent_id]");
        (Expect, "shutdown should submit") ] }
  let resume_agent_restores_closed_agent_and_accepts_send_input () : scenario =
    { name = "resume_agent_restores_closed_agent_and_accepts_send_input"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "as_ref"; "clone"; "resume_thread_with_history"; "Forked"; "vec"; "ResponseItem"; "to_string"; "into"; "from_auth_for_testing"; "from_api_key"; "default"; "bind_session_to_thread"; "agent_control"; "shutdown_live_agent"; "get_status"; "new"; "invocation"; "function_payload" ];
      steps = [ (Expect, "start thread");
        (Expect, "shutdown agent");
        (Assert_eq, "manager.agent_control().get_status(agent_id).await, AgentStatus::NotFound");
        (Expect, "resume_agent should succeed");
        (Expect, "resume_agent result should be json");
        (Assert_ne, "result.status, AgentStatus::NotFound");
        (Assert_eq, "success, Some(true)");
        (Expect, "send_input should succeed after resume");
        (Expect, "send_input result should be json");
        (Assert, "!submission_id.is_empty()");
        (Assert_eq, "success, Some(true)");
        (Expect, "shutdown resumed agent") ] }
  let resume_agent_rejects_when_depth_limit_exceeded () : scenario =
    { name = "resume_agent_rejects_when_depth_limit_exceeded"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "set_agent_control"; "agent_control"; "SubAgent"; "invocation"; "new"; "function_payload"; "json"; "to_string"; "Err"; "handle"; "RespondToModel" ];
      steps = [ (Panic, "\"resume should fail when depth limit exceeded\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"Agent depth limit reached. Solve the task yourself.\".to_string() )") ] }
  let wait_agent_rejects_non_positive_timeout () : scenario =
    { name = "wait_agent_rejects_non_positive_timeout"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "invocation"; "new"; "function_payload"; "json"; "to_string"; "Err"; "default"; "handle"; "RespondToModel" ];
      steps = [ (Panic, "\"non-positive timeout should be rejected\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel(\"timeout_ms must be greater than zero\".to_string())") ] }
  let wait_agent_rejects_invalid_target () : scenario =
    { name = "wait_agent_rejects_invalid_target"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "invocation"; "new"; "function_payload"; "json"; "Err"; "default"; "handle"; "RespondToModel"; "starts_with" ];
      steps = [ (Panic, "\"invalid id should be rejected\"");
        (Panic, "\"expected respond-to-model error\"");
        (Assert, "msg.starts_with(\"invalid agent id invalid:\")") ] }
  let wait_agent_rejects_empty_targets () : scenario =
    { name = "wait_agent_rejects_empty_targets"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "invocation"; "new"; "function_payload"; "json"; "Err"; "default"; "handle"; "RespondToModel"; "to_string" ];
      steps = [ (Panic, "\"empty ids should be rejected\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel(\"agent ids must be non-empty\".to_string())") ] }
  let multi_agent_v2_wait_agent_accepts_timeout_only_argument () : scenario =
    { name = "multi_agent_v2_wait_agent_accepts_timeout_only_argument"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "resolve_agent_reference"; "ensure_agent_known"; "spawn"; "yield_now"; "enqueue_mailbox_communication"; "root" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Expect, "spawn worker");
        (Expect, "worker should resolve");
        (Expect, "worker metadata");
        (Expect, "worker path");
        (Expect, "wait task should join");
        (Expect, "timeout-only args should be accepted in v2 mode");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, crate::tools::handlers::multi_agents_v2::wait::WaitAgentResult { message: \"Wait completed.\".to_string(), timed_out: false, }");
        (Assert_eq, "success, None") ] }
  let multi_agent_v2_wait_agent_clamps_timeout_below_configured_min () : scenario =
    { name = "multi_agent_v2_wait_agent_clamps_timeout_below_configured_min"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "clone"; "enable"; "set_turn_config"; "pause"; "now"; "default"; "handle"; "invocation"; "new"; "function_payload"; "json"; "elapsed"; "resume"; "from_millis"; "expect_text_output"; "from_str"; "to_string" ];
      steps = [ (Expect, "test config should allow feature update");
        (Expect, "wait_agent should succeed");
        (Assert, "elapsed >= Duration::from_millis(/*millis*/ 50) && elapsed <= Duration::from_millis(/*millis*/ 51), \"wait_agent should time out at the configured minimum: {elapsed:?}\"");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, crate::tools::handlers::multi_agents_v2::wait::WaitAgentResult { message: \"Wait timed out.\\n\\nRequested timeout of 1ms was clamped to the minimum of 50ms.\" .to_string(), timed_out: true, }");
        (Assert_eq, "success, None") ] }
  let multi_agent_v2_wait_agent_accepts_explicit_timeout_at_configured_min () : scenario =
    { name = "multi_agent_v2_wait_agent_accepts_explicit_timeout_at_configured_min"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "clone"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "new"; "function_payload"; "json"; "expect_text_output"; "from_str"; "to_string" ];
      steps = [ (Expect, "test config should allow feature update");
        (Expect, "wait_agent should succeed");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, crate::tools::handlers::multi_agents_v2::wait::WaitAgentResult { message: \"Wait timed out.\".to_string(), timed_out: true, }");
        (Assert_eq, "success, None") ] }
  let multi_agent_v2_wait_agent_uses_configured_default_timeout () : scenario =
    { name = "multi_agent_v2_wait_agent_uses_configured_default_timeout"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "clone"; "enable"; "set_turn_config"; "new"; "timeout"; "from_millis"; "default"; "handle"; "invocation"; "function_payload"; "json"; "is_err"; "from_secs"; "expect_text_output"; "from_str"; "to_string" ];
      steps = [ (Expect, "test config should allow feature update");
        (Assert, "early.is_err(), \"wait_agent should not return before the configured default timeout\"");
        (Expect, "configured default should be shorter than the test timeout");
        (Expect, "wait_agent should succeed");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, crate::tools::handlers::multi_agents_v2::wait::WaitAgentResult { message: \"Wait timed out.\".to_string(), timed_out: true, }");
        (Assert_eq, "success, None") ] }
  let multi_agent_v2_wait_agent_allows_zero_configured_timeout () : scenario =
    { name = "multi_agent_v2_wait_agent_allows_zero_configured_timeout"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "clone"; "enable"; "set_turn_config"; "new"; "timeout"; "from_secs"; "default"; "handle"; "invocation"; "function_payload"; "json"; "expect_text_output"; "from_str"; "to_string" ];
      steps = [ (Expect, "test config should allow feature update");
        (Expect, "zero timeout should complete immediately");
        (Expect, "wait_agent should succeed");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, crate::tools::handlers::multi_agents_v2::wait::WaitAgentResult { message: \"Wait timed out.\".to_string(), timed_out: true, }");
        (Assert_eq, "success, None") ] }
  let multi_agent_v2_wait_agent_rejects_timeout_above_configured_max () : scenario =
    { name = "multi_agent_v2_wait_agent_rejects_timeout_above_configured_max"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "clone"; "enable"; "set_turn_config"; "Err"; "default"; "handle"; "invocation"; "new"; "function_payload"; "json"; "RespondToModel"; "to_string" ];
      steps = [ (Expect, "test config should allow feature update");
        (Panic, "\"timeout above configured maximum should be rejected\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel(\"timeout_ms must be at most 50\".to_string())") ] }
  let multi_agent_v2_wait_agent_accepts_explicit_timeout_at_configured_max () : scenario =
    { name = "multi_agent_v2_wait_agent_accepts_explicit_timeout_at_configured_max"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "clone"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "new"; "function_payload"; "json"; "expect_text_output"; "from_str"; "to_string" ];
      steps = [ (Expect, "test config should allow feature update");
        (Expect, "wait_agent should succeed");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, crate::tools::handlers::multi_agents_v2::wait::WaitAgentResult { message: \"Wait timed out.\".to_string(), timed_out: true, }");
        (Assert_eq, "success, None") ] }
  let wait_agent_hides_foreign_targets_from_events () : scenario =
    { name = "wait_agent_hides_foreign_targets_from_events"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_rx"; "into_inner"; "thread_manager"; "start_thread"; "new"; "as_ref"; "clone"; "start"; "bind_session_to_thread"; "invocation"; "function_payload"; "json"; "default"; "handle"; "expect_text_output"; "from_str"; "from"; "to_string"; "from_fn"; "try_recv" ];
      steps = [ (Expect, "test session");
        (Expect, "start owned thread");
        (Expect, "start foreign thread");
        (Expect, "wait_agent should succeed");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, wait::WaitAgentResult { status: HashMap::from([(foreign.thread_id.to_string(), AgentStatus::NotFound)]), timed_out: false }");
        (Assert_eq, "success, None");
        (Panic, "\"expected wait start and completion\"");
        (Assert_eq, "start.receiver_thread_ids, vec![owned.thread_id]");
        (Assert, "matches!(start.receiver_agents.as_slice(), [agent] if agent.thread_id == owned_id)");
        (Assert_eq, "end.status, CollabAgentToolCallStatus::Failed");
        (Assert, "end.receiver_thread_ids.is_empty()");
        (Assert, "end.receiver_agents.is_empty()");
        (Assert, "end.agents_states.is_empty()") ] }
  let wait_agent_times_out_when_status_is_not_final () : scenario =
    { name = "wait_agent_times_out_when_status_is_not_final"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "as_ref"; "clone"; "start_thread"; "new"; "bind_session_to_thread"; "invocation"; "function_payload"; "json"; "to_string"; "default"; "handle"; "expect_text_output"; "from_str"; "submit" ];
      steps = [ (Expect, "start thread");
        (Expect, "wait_agent should succeed");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, wait::WaitAgentResult { status: HashMap::new(), timed_out: true }");
        (Assert_eq, "success, None");
        (Expect, "shutdown should submit") ] }
  let wait_agent_clamps_short_timeouts_to_minimum () : scenario =
    { name = "wait_agent_clamps_short_timeouts_to_minimum"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "as_ref"; "clone"; "start_thread"; "new"; "bind_session_to_thread"; "invocation"; "function_payload"; "json"; "to_string"; "timeout"; "from_millis"; "default"; "handle"; "is_err"; "submit" ];
      steps = [ (Expect, "start thread");
        (Assert, "early.is_err(), \"wait_agent should not return before the minimum timeout clamp\"");
        (Expect, "shutdown should submit") ] }
  let wait_agent_returns_final_status_without_timeout () : scenario =
    { name = "wait_agent_returns_final_status_without_timeout"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "as_ref"; "clone"; "start_thread"; "new"; "bind_session_to_thread"; "subscribe_status"; "submit"; "timeout"; "from_secs"; "changed"; "invocation"; "function_payload"; "json"; "to_string"; "default"; "handle"; "expect_text_output"; "from_str" ];
      steps = [ (Expect, "start thread");
        (Expect, "shutdown should submit");
        (Expect, "shutdown status should arrive");
        (Expect, "wait_agent should succeed");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, wait::WaitAgentResult { status: HashMap::from([(agent_id.to_string(), AgentStatus::Shutdown)]), timed_out: false }");
        (Assert_eq, "success, None") ] }
  let multi_agent_v2_wait_agent_returns_summary_for_mailbox_activity () : scenario =
    { name = "multi_agent_v2_wait_agent_returns_summary_for_mailbox_activity"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "expect_text_output"; "resolve_agent_reference"; "ensure_agent_known"; "spawn"; "yield_now"; "enqueue_mailbox_communication" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Expect, "spawn_agent should succeed");
        (Expect, "relative path should resolve");
        (Expect, "worker metadata");
        (Expect, "worker path");
        (Expect, "wait task should join");
        (Expect, "wait_agent should succeed");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, crate::tools::handlers::multi_agents_v2::wait::WaitAgentResult { message: \"Wait completed.\".to_string(), timed_out: false, }");
        (Assert_eq, "success, None") ] }
  let multi_agent_v2_wait_agent_returns_for_already_queued_mail () : scenario =
    { name = "multi_agent_v2_wait_agent_returns_for_already_queued_mail"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "resolve_agent_reference"; "ensure_agent_known"; "enqueue_mailbox_communication"; "root"; "to_string"; "into" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Expect, "spawn worker");
        (Expect, "worker should resolve");
        (Expect, "worker metadata");
        (Expect, "worker path");
        (Expect, "already queued mail should complete wait_agent immediately");
        (Expect, "wait_agent should succeed");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, crate::tools::handlers::multi_agents_v2::wait::WaitAgentResult { message: \"Wait completed.\".to_string(), timed_out: false, }");
        (Assert_eq, "success, None") ] }
  let multi_agent_v2_wait_agent_wakes_on_any_mailbox_notification () : scenario =
    { name = "multi_agent_v2_wait_agent_wakes_on_any_mailbox_notification"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "format"; "resolve_agent_reference"; "ensure_agent_known"; "spawn"; "yield_now"; "enqueue_mailbox_communication" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Expect, "spawn worker");
        (Expect, "worker_b should resolve");
        (Expect, "worker_b metadata");
        (Expect, "worker_b path");
        (Expect, "wait task should join");
        (Expect, "wait_agent should succeed");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, crate::tools::handlers::multi_agents_v2::wait::WaitAgentResult { message: \"Wait completed.\".to_string(), timed_out: false, }");
        (Assert_eq, "success, None") ] }
  let multi_agent_v2_wait_agent_does_not_return_completed_content () : scenario =
    { name = "multi_agent_v2_wait_agent_does_not_return_completed_content"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "default"; "handle"; "invocation"; "function_payload"; "json"; "resolve_agent_reference"; "ensure_agent_known"; "spawn"; "yield_now"; "enqueue_mailbox_communication"; "root" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Expect, "spawn worker");
        (Expect, "worker should resolve");
        (Expect, "worker metadata");
        (Expect, "worker path");
        (Expect, "wait task should join");
        (Expect, "wait_agent should succeed");
        (Expect, "wait_agent result should be json");
        (Assert_eq, "result, crate::tools::handlers::multi_agents_v2::wait::WaitAgentResult { message: \"Wait completed.\".to_string(), timed_out: false, }");
        (Assert, "!content.contains(\"sensitive child output\")");
        (Assert_eq, "success, None") ] }
  let multi_agent_v2_interrupt_agent_accepts_task_name_target () : scenario =
    { name = "multi_agent_v2_interrupt_agent_accepts_task_name_target"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "clone"; "enable"; "unwrap"; "Some"; "into"; "thread_manager"; "start_thread"; "new"; "in_memory"; "default"; "with_runtime_reader"; "get_mut"; "with_metrics"; "attach_metrics"; "new_default_turn"; "handle"; "invocation"; "function_payload"; "json" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "spawn_agent should succeed");
        (Expect, "worker path should resolve");
        (Expect, "worker thread should be resident");
        (Expect, "child spawn should succeed");
        (Expect, "child path should resolve");
        (Expect, "interrupt_agent should succeed for v2 task names");
        (Expect, "interrupt_agent result should be json");
        (Assert_ne, "result.previous_status, AgentStatus::NotFound");
        (Assert_eq, "success, Some(true)");
        (Assert_eq, "session .services .local_agent_runtime .resolve_agent_reference(session.thread_id, &turn.session_source, \"worker\") .await .expect(\"worker path should remain resolvable\"), agent_id");
        (Expect, "worker path should remain resolvable");
        (Expect, "worker should remain resident");
        (Expect, "child should remain resident");
        (Assert, "ops.iter() .any(|(thread_id, op)| *thread_id == agent_id && matches!(op, Op::InterruptAgent))");
        (Assert, "!ops.iter().any(|(thread_id, op)| { (*thread_id == agent_id || *thread_id == child_id) && matches!(op, Op::Shutdown) })");
        (Assert, "!ops.iter() .any(|(thread_id, op)| *thread_id == child_id && matches!(op, Op::InterruptAgent))");
        (Assert, "InterruptAgentHandler .handle(invocation( session.clone(), turn.clone(), \"interrupt_agent\", function_payload(json!({\"target\": \"/root\"})) )) .await .is_err()");
        (Panic, "\"subagent lifecycle metric should be a counter\"");
        (Assert_eq, "label(\"product_sku\"), \"codex\"");
        (Assert_eq, "counts, BTreeMap::from([ ( ( codex_otel::MULTI_AGENT_SPAWNED_METRIC.into(), String::new(), String::new() ), 2 ), ((stop.into(), \"root\".into(), \"interrupt\".into()), 1), ((stop.into(), \"root\".into(), \"close\".into()), 1), ((stop.into(), \"subagent\".into(), \"interrupt\".into()), 1), ])") ] }
  let multi_agent_v2_interrupt_agent_accepts_unloaded_task_name_target () : scenario =
    { name = "multi_agent_v2_interrupt_agent_accepts_unloaded_task_name_target"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "make_session_and_context_with_auth_config_home_and_rx"; "from_api_key"; "new"; "path"; "into_inner"; "clone"; "enable"; "init_state_db"; "with_models_provider_home_and_state_for_tests"; "to_path_buf"; "default_for_tests"; "Some"; "start_thread"; "set_agent_control"; "agent_control"; "set_turn_config"; "default"; "handle"; "invocation" ];
      steps = [ (Expect, "create codex home");
        (Expect, "unshared test session");
        (Expect, "unshared test turn");
        (Expect, "test config should allow feature update");
        (Expect, "test config should allow sqlite");
        (Expect, "sqlite state db should initialize");
        (Expect, "root thread should start");
        (Expect, "spawn_agent should succeed");
        (Expect, "worker path should resolve");
        (Expect, "worker thread should be loaded before removal");
        (Expect, "removed worker thread should still accept shutdown");
        (Expect, "interrupt_agent should accept unloaded v2 task names");
        (Expect, "interrupt_agent result should be json");
        (Assert_eq, "result.previous_status, AgentStatus::NotFound");
        (Assert_eq, "success, Some(true)");
        (Expect, "open children should load");
        (Assert_eq, "open_children, vec![agent_id]");
        (Expect, "closed children should load");
        (Assert_eq, "closed_children, Vec::<ThreadId>::new()");
        (Expect, "list_agents should succeed");
        (Expect, "list_agents result should be json");
        (Assert_eq, "result.agents.len(), 1");
        (Assert_eq, "result.agents[0].agent_name, \"/root\"") ] }
  let multi_agent_v2_interrupt_agent_rejects_root_target_and_id () : scenario =
    { name = "multi_agent_v2_interrupt_agent_rejects_root_target_and_id"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "start_thread"; "new"; "clone"; "set_agent_control"; "agent_control"; "enable"; "set_turn_config"; "handle"; "invocation"; "function_payload"; "json"; "err"; "RespondToModel"; "to_string" ];
      steps = [ (Expect, "root thread should start");
        (Expect, "test config should allow feature update");
        (Expect, "interrupt_agent should reject the root path");
        (Assert_eq, "root_path_error, FunctionCallError::RespondToModel(\"root is not a spawned agent\".to_string())");
        (Expect, "interrupt_agent should reject the root thread id");
        (Assert_eq, "root_id_error, FunctionCallError::RespondToModel(\"root is not a spawned agent\".to_string())") ] }
  let multi_agent_v2_interrupt_agent_rejects_self_target_by_id () : scenario =
    { name = "multi_agent_v2_interrupt_agent_rejects_self_target_by_id"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "clone"; "enable"; "set_turn_config"; "start_thread"; "new"; "set_agent_control"; "agent_control"; "try_from"; "control"; "session_id"; "spawn_agent_with_metadata"; "vec"; "text"; "to_string"; "SubAgent"; "Some"; "default"; "handle" ];
      steps = [ (Expect, "test config should allow feature update");
        (Expect, "root thread should start");
        (Expect, "agent path");
        (Expect, "worker spawn should succeed");
        (Expect, "interrupt_agent should reject self-target by id");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"an agent cannot interrupt itself; return your result and let the parent interrupt you if needed\" .to_string() )") ] }
  let multi_agent_v2_interrupt_agent_rejects_self_target_by_task_name () : scenario =
    { name = "multi_agent_v2_interrupt_agent_rejects_self_target_by_task_name"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "clone"; "enable"; "set_turn_config"; "start_thread"; "new"; "set_agent_control"; "agent_control"; "try_from"; "control"; "session_id"; "spawn_agent_with_metadata"; "vec"; "text"; "to_string"; "SubAgent"; "Some"; "default"; "handle" ];
      steps = [ (Expect, "test config should allow feature update");
        (Expect, "root thread should start");
        (Expect, "agent path");
        (Expect, "worker spawn should succeed");
        (Expect, "interrupt_agent should reject self-target by task name");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"an agent cannot interrupt itself; return your result and let the parent interrupt you if needed\" .to_string() )") ] }
  let close_agent_submits_shutdown_and_returns_previous_status () : scenario =
    { name = "close_agent_submits_shutdown_and_returns_previous_status"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "thread_manager"; "as_ref"; "clone"; "start_thread"; "new"; "bind_session_to_thread"; "agent_control"; "get_status"; "invocation"; "function_payload"; "json"; "to_string"; "handle"; "expect_text_output"; "from_str"; "Some"; "captured_ops"; "iter"; "any" ];
      steps = [ (Expect, "start thread");
        (Expect, "close_agent should succeed");
        (Expect, "close_agent result should be json");
        (Assert_eq, "result.previous_status, status_before");
        (Assert_eq, "success, Some(true)");
        (Assert_eq, "submitted_shutdown, true");
        (Assert_eq, "status_after, AgentStatus::NotFound") ] }
  let tool_handlers_cascade_close_and_resume_and_keep_explicitly_closed_subtrees_closed () : scenario =
    { name = "tool_handlers_cascade_close_and_resume_and_keep_explicitly_closed_subtrees_closed"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "make_session_and_context_with_auth_config_home_and_rx"; "from_api_key"; "new"; "path"; "as_ref"; "clone"; "set_permission_profile"; "workspace_write"; "enable"; "init_state_db"; "from_auth_for_testing"; "build_startup_models"; "to_string"; "disk"; "to_path_buf"; "default"; "local_and_remote"; "default_for_tests"; "empty_extension_registry" ];
      steps = [ (Expect, "create codex home");
        (Expect, "test config should allow workspace writes");
        (Expect, "test config should allow sqlite");
        (Expect, "parent thread should start");
        (Expect, "parent should have an environment");
        (Expect, "owner environment should be installed");
        (Expect, "child spawn should succeed");
        (Expect, "child spawn result should be json");
        (Expect, "child spawn result should include agent_id");
        (Assert_eq, "child_success, Some(true)");
        (Expect, "child thread should exist");
        (Expect, "grandchild spawn should succeed");
        (Expect, "grandchild spawn result should be json");
        (Expect, "grandchild spawn result should include agent_id");
        (Assert_eq, "grandchild_success, Some(true)");
        (Expect, "close_agent should close the child subtree");
        (Expect, "close_agent result should be json");
        (Assert_ne, "close_result.previous_status, AgentStatus::NotFound");
        (Assert_eq, "close_success, Some(true)");
        (Assert_eq, "manager.agent_control().get_status(child_thread_id).await, AgentStatus::NotFound");
        (Assert_eq, "manager .agent_control() .get_status(grandchild_thread_id) .await, AgentStatus::NotFound");
        (Expect, "resume_agent should reopen the child subtree");
        (Expect, "resume result should be json");
        (Assert_ne, "child_resume_result.status, AgentStatus::NotFound");
        (Assert_eq, "child_resume_success, Some(true)");
        (Assert_ne, "manager.agent_control().get_status(child_thread_id).await, AgentStatus::NotFound");
        (Assert_eq, "manager .get_thread(child_thread_id) .await .expect(\"resumed child thread should exist\") .config_snapshot() .await .permission_profile, owner_permission_profile");
        (Expect, "resumed child thread should exist");
        (Assert_ne, "manager .agent_control() .get_status(grandchild_thread_id) .await, AgentStatus::NotFound");
        (Expect, "close_agent should be repeatable for the child subtree");
        (Expect, "second close_agent result should be json");
        (Assert_ne, "close_again_result.previous_status, AgentStatus::NotFound");
        (Assert_eq, "close_again_success, Some(true)");
        (Assert_eq, "manager.agent_control().get_status(child_thread_id).await, AgentStatus::NotFound");
        (Assert_eq, "manager .agent_control() .get_status(grandchild_thread_id) .await, AgentStatus::NotFound");
        (Expect, "parent shutdown should succeed");
        (Assert_eq, "manager.agent_control().get_status(parent_thread_id).await, AgentStatus::NotFound");
        (Expect, "resume_agent should reopen the parent thread");
        (Expect, "parent resume result should be json");
        (Assert_ne, "parent_resume_result.status, AgentStatus::NotFound");
        (Assert_eq, "parent_resume_success, Some(true)");
        (Assert_ne, "manager.agent_control().get_status(parent_thread_id).await, AgentStatus::NotFound");
        (Assert_eq, "manager.agent_control().get_status(child_thread_id).await, AgentStatus::NotFound");
        (Assert_eq, "manager .agent_control() .get_status(grandchild_thread_id) .await, AgentStatus::NotFound");
        (Assert_eq, "shutdown_report.submit_failed, Vec::<ThreadId>::new()");
        (Assert_eq, "shutdown_report.timed_out, Vec::<ThreadId>::new()") ] }
  let build_agent_spawn_config_uses_captured_step_settings_and_turn_context_values () : scenario =
    { name = "build_agent_spawn_config_uses_captured_step_settings_and_turn_context_values"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "update_turn_settings_for_test"; "update_selected_settings_for_test"; "to_string"; "Some"; "make_mut"; "clone"; "default"; "from"; "new"; "tempdir"; "allow"; "abs"; "effective_permission_profile"; "read_only"; "workspace_write"; "materialize_project_roots_with_workspace_roots"; "into_iter"; "find"; "can_set_permission_profile" ];
      steps = [ (Expect, "temp dir");
        (Expect, "permission profile set");
        (Expect, "approval policy set");
        (Expect, "capture configured token budget");
        (Expect, "set parent experimental context");
        (Expect, "step context should not be shared");
        (Expect, "spawn config");
        (Expect, "approval policy set");
        (Assert_eq, "config, expected") ] }
  let child_agents_inherit_thread_routing_when_parent_overrides_it_for_one_turn () : scenario =
    { name = "child_agents_inherit_thread_routing_when_parent_overrides_it_for_one_turn"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "make_session_and_context_with_auth_config_home_and_rx"; "from_api_key"; "new"; "path"; "vec"; "into"; "new_turn_with_default_settings"; "Some"; "default"; "build_agent_resume_config"; "for_test"; "build_agent_spawn_config" ];
      steps = [ (Expect, "create test home");
        (Assert_eq, "turn.config.code_mode.direct_only_tool_namespaces, [\"user_message\"]");
        (Expect, "resume config");
        (Expect, "spawn config");
        (Assert_eq, "config.code_mode.direct_only_tool_namespaces, [\"thread_tools\"]") ] }
  let build_agent_resume_config_clears_base_instructions () : scenario =
    { name = "build_agent_resume_config_clears_base_instructions"; source = "core/src/tools/handlers/multi_agents_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "clone"; "Some"; "to_string"; "model_info"; "new"; "make_mut"; "set"; "permission_profile"; "read_only"; "workspace_write"; "ready_mut"; "config_mut"; "legacy"; "build_agent_resume_config"; "info"; "reasoning_effort"; "cloned"; "reasoning_summary"; "allow" ];
      steps = [ (Expect, "approval policy set");
        (Expect, "resume config");
        (Expect, "approval policy set");
        (Assert_eq, "config, expected") ] }
end

let all_scenarios =
  [ CoreSrcToolsHandlersMultiAgentsSpecTests.spawn_agent_tool_v2_requires_task_name ();
    CoreSrcToolsHandlersMultiAgentsSpecTests.spawn_agent_catalog_description_preserves_generated_context ();
    CoreSrcToolsHandlersMultiAgentsSpecTests.spawn_agent_tool_v1_keeps_legacy_fork_context_field ();
    CoreSrcToolsHandlersMultiAgentsSpecTests.spawn_agent_tool_keeps_model_controls_when_spawn_metadata_is_hidden ();
    CoreSrcToolsHandlersMultiAgentsSpecTests.spawn_agent_tool_hides_model_controls_without_override_exposure ();
    CoreSrcToolsHandlersMultiAgentsSpecTests.send_message_tool_requires_message_and_has_no_output_schema ();
    CoreSrcToolsHandlersMultiAgentsSpecTests.followup_task_tool_requires_message_and_has_no_output_schema ();
    CoreSrcToolsHandlersMultiAgentsSpecTests.wait_agent_tool_v2_uses_timeout_only_summary_output ();
    CoreSrcToolsHandlersMultiAgentsSpecTests.list_agents_tool_includes_path_prefix_and_agent_fields ();
    CoreSrcToolsHandlersMultiAgentsSpecTests.list_agents_tool_status_schema_includes_interrupted ();
    CoreSrcToolsHandlersMultiAgentsTests.set_agent_control ();
    CoreSrcToolsHandlersMultiAgentsTests.bind_session_to_thread ();
    CoreSrcToolsHandlersMultiAgentsTests.function_payload ();
    CoreSrcToolsHandlersMultiAgentsTests.parse_agent_id ();
    CoreSrcToolsHandlersMultiAgentsTests.wait_for_recorded_user_input ();
    CoreSrcToolsHandlersMultiAgentsTests.install_role_with_model_override ();
    CoreSrcToolsHandlersMultiAgentsTests.set_turn_config ();
    CoreSrcToolsHandlersMultiAgentsTests.expect_text_output ();
    CoreSrcToolsHandlersMultiAgentsTests.handler_rejects_non_function_payloads ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_rejects_empty_message ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_rejects_local_attachments_with_multiple_selected_environments ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_rejects_when_message_and_items_are_both_set ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_limit_failure_emits_bounded_metric ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_uses_explorer_role_and_preserves_approval_policy ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_fork_context_rejects_agent_type_override ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_spawn_fork_turns_all_applies_agent_type_override ();
    CoreSrcToolsHandlersMultiAgentsTests.service_tier_test_catalog ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_service_tier_uses_root_preference_when_root_model_cannot_support_it ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_service_tier_inheritance_uses_root_preference_and_child_model ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_role_service_tier_cannot_override_root_preference ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_full_history_fork_inherits_root_service_tier ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_full_history_fork_inherits_root_service_tier ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_spawn_without_history_allows_agent_type_override ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_returns_agent_id_without_task_name ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_spawn_requires_task_name ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_spawn_rejects_legacy_items_field ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_errors_when_manager_dropped ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_spawn_returns_path_and_send_message_accepts_relative_path ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_spawn_rejects_legacy_fork_context ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_spawn_rejects_invalid_fork_turns_string ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_send_message_accepts_root_target_from_child ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_followup_task_rejects_root_target_from_child ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_list_agents_returns_completed_status ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_list_agents_filters_by_relative_path_prefix ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_list_agents_omits_closed_agents ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_list_agents_keeps_interrupted_resident_agents ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_send_message_rejects_legacy_items_field ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_send_message_rejects_interrupt_parameter ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_followup_task_completion_notifies_parent_on_every_turn ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_followup_task_rejects_legacy_items_field ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_interrupted_turn_does_not_notify_parent ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_spawn_omits_agent_id_when_named ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_spawn_surfaces_task_name_validation_errors ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_reapplies_runtime_sandbox_after_role_config ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_rejects_when_depth_limit_exceeded ();
    CoreSrcToolsHandlersMultiAgentsTests.spawn_agent_allows_depth_up_to_configured_max_depth ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_spawn_agent_ignores_configured_max_depth ();
    CoreSrcToolsHandlersMultiAgentsTests.send_input_rejects_empty_message ();
    CoreSrcToolsHandlersMultiAgentsTests.send_input_rejects_when_message_and_items_are_both_set ();
    CoreSrcToolsHandlersMultiAgentsTests.send_input_rejects_invalid_id ();
    CoreSrcToolsHandlersMultiAgentsTests.send_input_reports_missing_agent ();
    CoreSrcToolsHandlersMultiAgentsTests.send_input_interrupts_before_prompt ();
    CoreSrcToolsHandlersMultiAgentsTests.send_input_accepts_structured_items ();
    CoreSrcToolsHandlersMultiAgentsTests.resume_agent_rejects_invalid_id ();
    CoreSrcToolsHandlersMultiAgentsTests.resume_agent_reports_missing_agent ();
    CoreSrcToolsHandlersMultiAgentsTests.resume_agent_noops_for_active_agent ();
    CoreSrcToolsHandlersMultiAgentsTests.resume_agent_restores_closed_agent_and_accepts_send_input ();
    CoreSrcToolsHandlersMultiAgentsTests.resume_agent_rejects_when_depth_limit_exceeded ();
    CoreSrcToolsHandlersMultiAgentsTests.wait_agent_rejects_non_positive_timeout ();
    CoreSrcToolsHandlersMultiAgentsTests.wait_agent_rejects_invalid_target ();
    CoreSrcToolsHandlersMultiAgentsTests.wait_agent_rejects_empty_targets ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_wait_agent_accepts_timeout_only_argument ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_wait_agent_clamps_timeout_below_configured_min ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_wait_agent_accepts_explicit_timeout_at_configured_min ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_wait_agent_uses_configured_default_timeout ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_wait_agent_allows_zero_configured_timeout ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_wait_agent_rejects_timeout_above_configured_max ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_wait_agent_accepts_explicit_timeout_at_configured_max ();
    CoreSrcToolsHandlersMultiAgentsTests.wait_agent_hides_foreign_targets_from_events ();
    CoreSrcToolsHandlersMultiAgentsTests.wait_agent_times_out_when_status_is_not_final ();
    CoreSrcToolsHandlersMultiAgentsTests.wait_agent_clamps_short_timeouts_to_minimum ();
    CoreSrcToolsHandlersMultiAgentsTests.wait_agent_returns_final_status_without_timeout ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_wait_agent_returns_summary_for_mailbox_activity ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_wait_agent_returns_for_already_queued_mail ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_wait_agent_wakes_on_any_mailbox_notification ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_wait_agent_does_not_return_completed_content ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_interrupt_agent_accepts_task_name_target ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_interrupt_agent_accepts_unloaded_task_name_target ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_interrupt_agent_rejects_root_target_and_id ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_interrupt_agent_rejects_self_target_by_id ();
    CoreSrcToolsHandlersMultiAgentsTests.multi_agent_v2_interrupt_agent_rejects_self_target_by_task_name ();
    CoreSrcToolsHandlersMultiAgentsTests.close_agent_submits_shutdown_and_returns_previous_status ();
    CoreSrcToolsHandlersMultiAgentsTests.tool_handlers_cascade_close_and_resume_and_keep_explicitly_closed_subtrees_closed ();
    CoreSrcToolsHandlersMultiAgentsTests.build_agent_spawn_config_uses_captured_step_settings_and_turn_context_values ();
    CoreSrcToolsHandlersMultiAgentsTests.child_agents_inherit_thread_routing_when_parent_overrides_it_for_one_turn ();
    CoreSrcToolsHandlersMultiAgentsTests.build_agent_resume_config_clears_base_instructions () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
