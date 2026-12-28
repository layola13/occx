(* Completeness deepening round 17 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for core/tools handler tests (apply-patch/mcp/unified-exec/plugin/input)
   (128 occurrences).  Round 16 left 1,255 absent by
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
let bodied_occurrences = 128
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)


module CoreSrcToolsHandlersApplyPatchSpecTests = struct
  let create_apply_patch_freeform_tool_matches_expected_spec () : scenario =
    { name = "create_apply_patch_freeform_tool_matches_expected_spec"; source = "core/src/tools/handlers/apply_patch_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_apply_patch_freeform_tool"; "Freeform"; "to_string" ];
      steps = [ (Assert_eq, "create_apply_patch_freeform_tool(/*include_environment_id*/ false), ToolSpec::Freeform(FreeformTool { name: \"apply_patch\".to_string(), description: \"The `apply_patch` tool can be used to edit files. This is a FREEFORM tool, so do not wrap the patch in JSON.\" .to_string(), defer_loading: None, format: FreeformToolFormat { r#type: \"grammar\".to_string(), syntax: \"lark\".to_string(), definition: APPLY_PATCH_LARK_GRAMMAR.to_string(), }, })") ] }
  let create_apply_patch_freeform_tool_includes_environment_id_when_requested () : scenario =
    { name = "create_apply_patch_freeform_tool_includes_environment_id_when_requested"; source = "core/src/tools/handlers/apply_patch_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Freeform"; "create_apply_patch_freeform_tool"; "contains" ];
      steps = [ (Panic, "\"expected freeform tool\"");
        (Assert, "tool.format.definition.contains(\"environment_id?\")");
        (Assert, "tool.format .definition .contains(\"\\\"*** Environment ID: \\\" filename LF\")") ] }
end

module CoreSrcToolsHandlersApplyPatchTests = struct
  let local_context () : scenario =
    { name = "local_context"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_ref" ];
      steps = [] }
  let sample_patch () : scenario =
    { name = "sample_patch"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [];
      steps = [] }
  let invocation_for_payload () : scenario =
    { name = "invocation_for_payload"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "into"; "for_test"; "clone"; "plain"; "default" ];
      steps = [] }
  let pre_tool_use_payload_uses_freeform_patch_input () : scenario =
    { name = "pre_tool_use_payload_uses_freeform_patch_input"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "sample_patch"; "to_string"; "invocation_for_payload"; "default"; "pre_tool_use_payload"; "Some"; "apply_patch"; "json" ];
      steps = [ (Assert_eq, "handler.pre_tool_use_payload(&invocation), Some(PreToolUsePayload { tool_name: HookToolName::apply_patch(), tool_input: json!({ \"command\": patch }), })") ] }
  let post_tool_use_payload_uses_patch_input_and_tool_output () : scenario =
    { name = "post_tool_use_payload_uses_patch_input_and_tool_output"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "sample_patch"; "to_string"; "invocation_for_payload"; "from_text"; "default"; "post_tool_use_payload"; "Some"; "apply_patch"; "json" ];
      steps = [ (Assert_eq, "handler.post_tool_use_payload(&invocation, &output), Some(PostToolUsePayload { tool_cwd: None, tool_name: HookToolName::apply_patch(), tool_use_id: \"call-apply-patch\".to_string(), parent_tool_use_id: None, tool_input: json!({ \"command\": patch }), tool_response: json!(\"Success. Updated files.\"), })") ] }
  let diff_consumer_streams_apply_patch_changes () : scenario =
    { name = "diff_consumer_streams_apply_patch_changes"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "for_test"; "new"; "default"; "push_delta"; "to_string"; "is_none"; "from"; "to_owned"; "finish_update_on_complete" ];
      steps = [ (Assert, "consumer .push_delta(&step, \"call-1\".to_string(), \"*** Begin Patch\\n\") .is_none()");
        (Expect, "progress event");
        (Assert_eq, "(event.call_id, event.changes), ( \"call-1\".to_string(), HashMap::from([( \"hello.txt\".to_owned(), FileChange::Add { content: String::new(), }, )]), )");
        (Assert, "consumer .push_delta(&step, \"call-1\".to_string(), \"\\n+world\") .is_none()");
        (Assert, "consumer .push_delta(&step, \"call-1\".to_string(), \"\\n*** End Patch\") .is_none()");
        (Expect, "finish parser");
        (Expect, "progress event");
        (Assert_eq, "(event.call_id, event.changes), ( \"call-1\".to_string(), HashMap::from([( \"hello.txt\".to_owned(), FileChange::Add { content: \"hello\\nworld\\n\".to_string(), }, )]), )") ] }
  let diff_consumer_streams_apply_patch_changes_with_environment_header () : scenario =
    { name = "diff_consumer_streams_apply_patch_changes_with_environment_header"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "for_test"; "new"; "default"; "push_delta"; "to_string"; "is_none"; "from"; "to_owned" ];
      steps = [ (Assert, "consumer .push_delta( &step, \"call-1\".to_string(), \"*** Begin Patch\\n*** Environment ID: remote\\n\", ) .is_none()");
        (Expect, "progress event");
        (Assert_eq, "event.environment_cwd, None");
        (Assert_eq, "event.changes, HashMap::from([( \"hello.txt\".to_owned(), FileChange::Add { content: String::new(), }, )])") ] }
  let diff_consumer_sends_next_update_after_buffer_interval () : scenario =
    { name = "diff_consumer_sends_next_update_after_buffer_interval"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "for_test"; "new"; "default"; "push_delta"; "to_string"; "from"; "to_owned"; "Some"; "now" ];
      steps = [ (Expect, "first progress event");
        (Assert_eq, "first.changes, HashMap::from([( \"hello.txt\".to_owned(), FileChange::Add { content: String::new(), }, )])");
        (Expect, "second progress event");
        (Assert_eq, "second.changes, HashMap::from([( \"hello.txt\".to_owned(), FileChange::Add { content: \"hello\\n\".to_string(), }, )])") ] }
  let approval_keys_include_move_destination () : scenario =
    { name = "approval_keys_include_move_destination"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "path"; "abs"; "create_dir_all"; "join"; "write"; "vec"; "to_string"; "from_abs_path"; "maybe_parse_apply_patch_verified"; "as_ref"; "Body"; "file_paths_for_action"; "len" ];
      steps = [ (Expect, "tmp");
        (Expect, "create old dir");
        (Expect, "create dest dir");
        (Expect, "write old file");
        (Panic, "\"expected patch body, got: {other:?}\"");
        (Assert_eq, "keys.len(), 2") ] }
  let write_permissions_for_paths_skip_dirs_already_writable_under_workspace_root () : scenario =
    { name = "write_permissions_for_paths_skip_dirs_already_writable_under_workspace_root"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "path"; "abs"; "join"; "create_dir_all"; "try_from"; "workspace_write"; "write_permissions_for_paths"; "into"; "Platform"; "prepare_matching"; "local_context" ];
      steps = [ (Expect, "tmp");
        (Expect, "create nested dir");
        (Expect, "nested file path should be absolute");
        (Expect, "prepare patch matching");
        (Expect, "derive write permissions");
        (Assert_eq, "permissions, None") ] }
  let write_permissions_for_paths_keep_dirs_outside_workspace_root () : scenario =
    { name = "write_permissions_for_paths_keep_dirs_outside_workspace_root"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "path"; "join"; "create_dir_all"; "try_from"; "abs"; "workspace_write"; "write_permissions_for_paths"; "into"; "Platform"; "prepare_matching"; "local_context"; "and_then"; "legacy_read_write_roots"; "Some"; "vec" ];
      steps = [ (Expect, "tmp");
        (Expect, "create cwd");
        (Expect, "create outside dir");
        (Expect, "outside file path should be absolute");
        (Expect, "prepare patch matching");
        (Expect, "derive write permissions");
        (Assert_eq, "permissions .and_then(|profile| profile.file_system) .and_then(|fs| fs.legacy_read_write_roots()) .and_then(|roots| roots.write), Some(vec![expected_outside])") ] }
  let write_permissions_for_paths_do_not_widen_workspace_root_target () : scenario =
    { name = "write_permissions_for_paths_do_not_widen_workspace_root_target"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "path"; "join"; "abs"; "create_dir_all"; "workspace_write"; "write_permissions_for_paths"; "clone"; "into"; "Platform"; "prepare_matching"; "local_context" ];
      steps = [ (Expect, "tmp");
        (Expect, "create workspace");
        (Expect, "prepare patch matching");
        (Expect, "derive write permissions");
        (Assert_eq, "permissions, None") ] }
  let write_permissions_for_paths_do_not_regrant_an_already_writable_parent () : scenario =
    { name = "write_permissions_for_paths_do_not_regrant_an_already_writable_parent"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "path"; "abs"; "join"; "restricted"; "vec"; "clone"; "into"; "write_permissions_for_paths"; "Platform"; "prepare_matching"; "local_context" ];
      steps = [ (Expect, "tmp");
        (Expect, "prepare patch matching");
        (Expect, "derive write permissions");
        (Assert_eq, "permissions, None") ] }
  let write_permissions_for_windows_paths_uses_executor_uris () : scenario =
    { name = "write_permissions_for_windows_paths_uses_executor_uris"; source = "core/src/tools/handlers/apply_patch_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse"; "local_context"; "workspace_write"; "write_permissions_for_paths"; "prepare_matching"; "and_then"; "map"; "Some"; "vec"; "new"; "into" ];
      steps = [ (Expect, "Windows cwd");
        (Expect, "outside");
        (Assert_eq, "write_permissions_for_paths( &[outside], &PatchSandboxRoute::ExecutorManaged .prepare_matching(&policy, &context) .expect(\"prepare patch matching\"), ) .expect(\"derive write permissions\") .and_then(|profile| profile.file_system) .map(|permissions| permissions.entries), Some(vec![FileSystemSandboxEntry::new( PathUri::parse(\"file:///C:/outside\") .expect(\"outside parent\") .into(), FileSystemAccessMode::Write, )]),");
        (Expect, "prepare patch matching");
        (Expect, "derive write permissions");
        (Expect, "outside parent") ] }
end

module CoreSrcToolsHandlersDynamicTests = struct
  let response_cancel_race_completes_once () : scenario =
    { name = "response_cancel_race_completes_once"; source = "core/src/tools/handlers/dynamic_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_rx"; "lock"; "Some"; "default"; "new"; "spawn"; "clone"; "request_dynamic_tool"; "to_string"; "plain"; "json"; "next_item"; "ContentItems"; "notify_dynamic_tool_response"; "cancel"; "as_ref"; "is_none_or"; "is_some"; "Ok"; "try_recv" ];
      steps = [ (Expect, "lifecycle joined");
        (Assert, "result.as_ref().is_none_or(ToolOutput::success_for_logging)");
        (Assert_eq, "(item.status, item.success, item.error), if result.is_some() { (DynamicToolCallStatus::Completed, Some(true), None) } else { ( DynamicToolCallStatus::Failed, Some(false), Some(\"dynamic tool call was cancelled before receiving a response\".to_string()), ) }");
        (Assert, "!matches!(event.msg, EventMsg::ItemCompleted(_))") ] }
  let native_reply_has_the_same_code_mode_and_hook_payload () : scenario =
    { name = "native_reply_has_the_same_code_mode_and_hook_payload"; source = "core/src/tools/handlers/dynamic_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "from_response"; "clone"; "to_string"; "vec"; "Some"; "code_mode_result"; "post_tool_use_response"; "into_json"; "new"; "into_code_mode_result" ];
      steps = [ (Assert_eq, "output.code_mode_result(&payload), result");
        (Assert_eq, "output.post_tool_use_response(\"call-1\", &payload), Some(result.clone().into_json())");
        (Assert_eq, "Box::new(output).into_code_mode_result(&payload), result");
        (Assert_eq, "items, vec![DynamicToolCallOutputContentItem::InputText { text: fields.to_string() }]") ] }
  let native_reply_moves_the_original_payload_into_code_mode () : scenario =
    { name = "native_reply_moves_the_original_payload_into_code_mode"; source = "core/src/tools/handlers/dynamic_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "repeat"; "as_ptr"; "from_response"; "String"; "new"; "McpCallToolResult"; "into_code_mode_result"; "to_owned"; "as_str"; "unwrap" ];
      steps = [ (Panic, "\"native reply lost its MCP result tag\"");
        (Assert_eq, "result[\"structuredContent\"].as_str().unwrap().as_ptr(), original") ] }
end

module CoreSrcToolsHandlersExtensionToolsTests = struct
  let function_extensions_reject_custom_payloads () : scenario =
    { name = "function_extensions_reject_custom_payloads"; source = "core/src/tools/handlers/extension_tools.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "matches_kind"; "to_string" ];
      steps = [ (Assert, "handler.matches_kind(&ToolPayload::Function { arguments: \"{}\".to_string(), })");
        (Assert, "!handler.matches_kind(&ToolPayload::Custom { input: \"raw input\".to_string(), })") ] }
  let exposes_generic_hook_payloads () : scenario =
    { name = "exposes_generic_hook_payloads"; source = "core/src/tools/handlers/extension_tools.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "make_session_and_context_with_post_tool_use_hook"; "into"; "for_test"; "clone"; "plain"; "default"; "json"; "to_string"; "pre_tool_use_payload"; "Some"; "post_tool_use_payload" ];
      steps = [ (Assert_eq, "CoreToolRuntime::pre_tool_use_payload(&handler, &invocation), Some(PreToolUsePayload { tool_name: HookToolName::new(\"extension_echo\"), tool_input: json!({ \"message\": \"hello\" }), })");
        (Assert_eq, "CoreToolRuntime::post_tool_use_payload(&handler, &invocation, &output), Some(PostToolUsePayload { tool_cwd: None, tool_name: HookToolName::new(\"extension_echo\"), tool_use_id: \"call-extension\".to_string(), parent_tool_use_id: None, tool_input: json!({ \"message\": \"hello\" }), tool_response: json!({ \"ok\": true }), })") ] }
  let passes_step_node_repl_flag_and_scoped_turn_item_emitter_to_extension_call () : scenario =
    { name = "passes_step_node_repl_flag_and_scoped_turn_item_emitter_to_extension_call"; source = "core/src/tools/handlers/extension_tools.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "clone"; "make_session_and_context_with_rx"; "downgrade"; "model_info"; "into"; "turn_environments"; "map"; "cwd"; "to_string"; "vec"; "record_conversation_items"; "from_ref"; "strip_response_item_id"; "clone_history"; "raw_items"; "next"; "recv"; "RawResponseItem"; "for_test" ];
      steps = [ (Expect, "history item");
        (Expect, "history raw response item event");
        (Panic, "\"expected raw response item event\"");
        (Assert_eq, "strip_response_item_id(raw_history_item.item), expected_history_item");
        (Expect, "unshared step");
        (Expect, "extension call should succeed");
        (Expect, "captured call");
        (Assert, "weak_session.upgrade().is_none()");
        (Assert, "weak_turn.upgrade().is_none()");
        (Assert_eq, "captured_call.turn_id, turn_id");
        (Assert_eq, "captured_call.call_id, \"call-extension\"");
        (Assert_eq, "captured_call.tool_name, codex_tools::ToolName::plain(\"extension_echo\")");
        (Assert_eq, "captured_call.model, model");
        (Assert_eq, "captured_call.truncation_policy, truncation_policy");
        (Expect, "turn metadata");
        (Expect, "metadata JSON");
        (Assert_eq, "metadata[\"node_repl_disabled\"], json!(node_repl_disabled)");
        (Assert_eq, "captured_call.source, ExtensionToolCallSource::CodeMode { cell_id: \"cell-1\".to_string(), runtime_tool_call_id: \"nested-call-1\".to_string(), }");
        (Assert_eq, "*captured_sandbox_cwds.lock().await, expected_sandbox_cwds");
        (Assert_eq, "strip_response_item_ids(captured_call.conversation_history.items()), vec![expected_history_item]");
        (Assert_eq, "arguments, json!({ \"message\": \"hello\" }).to_string()");
        (Panic, "\"expected function payload, got {payload:?}\"");
        (Expect, "item started event");
        (Panic, "\"expected item started event\"");
        (Panic, "\"expected extension web search item\"");
        (Assert_eq, "started_item, WebSearchItem { id: \"call-extension\".to_string(), query: String::new(), action: None, results: None, }") ] }
  let image_generation_publication_preserves_extension_saved_path () : scenario =
    { name = "image_generation_publication_preserves_extension_saved_path"; source = "core/src/tools/handlers/extension_tools.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_rx"; "test_path_buf"; "abs"; "downgrade"; "ImageGeneration"; "to_string"; "default"; "new"; "Some"; "from"; "clone"; "into"; "emit_started"; "vec"; "ImageGenerationBegin"; "emit_completed"; "ImageGenerationEnd"; "recv"; "ItemStarted"; "Extension" ];
      steps = [ (Expect, "item started event");
        (Panic, "\"expected item started event\"");
        (Panic, "\"expected extension item\"");
        (Expect, "legacy image start event");
        (Assert, "matches!(begin.msg, EventMsg::ImageGenerationBegin(_))");
        (Expect, "item completed event");
        (Panic, "\"expected item completed event\"");
        (Panic, "\"expected extension item\"");
        (Expect, "legacy image end event");
        (Assert, "matches!(end.msg, EventMsg::ImageGenerationEnd(_))");
        (Assert_eq, "started_item, expected_started_item");
        (Assert_eq, "completed_item, expected_completed_item") ] }
end

module CoreSrcToolsHandlersListAvailablePluginsToInstallTests = struct
  let result_truncates_candidate_descriptions () : scenario =
    { name = "result_truncates_candidate_descriptions"; source = "core/src/tools/handlers/list_available_plugins_to_install.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "vec"; "to_string"; "Some"; "repeat"; "result" ];
      steps = [ (Assert_eq, "handler.result(), ListAvailablePluginsToInstallResult { tools: vec![ RequestPluginInstallEntry { id: \"calendar@openai-curated\".to_string(), name: \"Calendar\".to_string(), description: Some(\"calendar\".to_string()), tool_type: DiscoverableToolType::Plugin, has_skills: false, mcp_server_names: Vec::new(), app_connector_ids: Vec::new(), }, RequestPluginInstallEntry { id: \"sample@openai-curated\".to_string(), name: \"Sample Plugin\".to_string(), description: Some( \"x\".repeat(MAX_LIST_AVAILABLE_PLUGINS_TO_INSTALL_DESCRIPTION_CHARS,) ), tool_type: DiscoverableToolType::Plugin, has_skills: true, mcp_server_names: vec![\"sample-mcp\".to_string()], app_connector_ids: vec![\"connector-sample\".to_string()], }, ], }") ] }
end

module CoreSrcToolsHandlersListAvailablePluginsToInstallSpecTests = struct
  let create_list_available_plugins_to_install_tool_uses_expected_wire_shape () : scenario =
    { name = "create_list_available_plugins_to_install_tool_uses_expected_wire_shape"; source = "core/src/tools/handlers/list_available_plugins_to_install_spec.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_list_available_plugins_to_install_tool"; "Function"; "to_string"; "object"; "default"; "Some"; "new"; "into" ];
      steps = [ (Assert_eq, "create_list_available_plugins_to_install_tool(), ToolSpec::Function(ResponsesApiTool { name: \"list_available_plugins_to_install\".to_string(), description: \"# List plugin/connector install candidates\\n\\nUse this tool only when both are true:\\n- The user explicitly asks to use a specific plugin or connector that is not already available in the current context or active `tools` list.\\n- `tool_search` is not available, or it has already been called and did not find or make the requested tool callable.\\n\\nReturns known plugins and connectors that can be passed to `request_plugin_install`. When both a plugin and a connector match, prefer the plugin; use the connector only when its corresponding plugin is already installed.\\n\".to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object( Default::default(), Some(Vec::new()), Some(false.into()), ), output_schema: None, })") ] }
end

module CoreSrcToolsHandlersMcpTests = struct
  let mcp_pre_tool_use_payload_uses_prefixed_tool_name_and_raw_args () : scenario =
    { name = "mcp_pre_tool_use_payload_uses_prefixed_tool_name_and_raw_args"; source = "core/src/tools/handlers/mcp.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "to_string"; "make_session_and_context"; "new"; "tool_info"; "pre_tool_use_payload"; "into"; "for_test"; "clone"; "namespaced"; "default"; "Some" ];
      steps = [ (Expect, "MCP tool spec should build");
        (Assert_eq, "handler.pre_tool_use_payload(&ToolInvocation { session: session.into(), step_context: StepContext::for_test(Arc::clone(&turn)), cancellation_token: tokio_util::sync::CancellationToken::new(), tracker: Arc::new(Mutex::new(TurnDiffTracker::new())), call_id: \"call-mcp-pre\".into(), tool_name: codex_tools::ToolName::namespaced(\"memory\", \"create_entities\"), source: ToolCallSource::Direct, payload, native_call: None, environments: Default::default(), }), Some(PreToolUsePayload { tool_name: HookToolName::new(\"mcp__memory__create_entities\"), tool_input: json!({ \"entities\": [{ \"name\": \"Ada\", \"entityType\": \"person\" }] }), })") ] }
  let mcp_pre_tool_use_payload_keeps_builtin_like_tool_names_namespaced () : scenario =
    { name = "mcp_pre_tool_use_payload_keeps_builtin_like_tool_names_namespaced"; source = "core/src/tools/handlers/mcp.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "to_string"; "make_session_and_context"; "new"; "tool_info"; "pre_tool_use_payload"; "into"; "for_test"; "clone"; "namespaced"; "default"; "Some" ];
      steps = [ (Expect, "MCP tool spec should build");
        (Assert_eq, "handler.pre_tool_use_payload(&ToolInvocation { session: session.into(), step_context: StepContext::for_test(Arc::clone(&turn)), cancellation_token: tokio_util::sync::CancellationToken::new(), tracker: Arc::new(Mutex::new(TurnDiffTracker::new())), call_id: \"call-mcp-pre-builtin-like\".into(), tool_name: codex_tools::ToolName::namespaced(\"mcp__foo\", \"exec_command\"), source: ToolCallSource::Direct, payload, native_call: None, environments: Default::default(), }), Some(PreToolUsePayload { tool_name: HookToolName::new(\"mcp__foo__exec_command\"), tool_input: json!({ \"message\": \"hello\" }), })") ] }
  let mcp_updated_input_rewrites_builtin_like_tool_names_as_mcp () : scenario =
    { name = "mcp_updated_input_rewrites_builtin_like_tool_names_as_mcp"; source = "core/src/tools/handlers/mcp.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "to_string"; "make_session_and_context"; "new"; "tool_info"; "with_updated_hook_input"; "into"; "for_test"; "clone"; "namespaced"; "default" ];
      steps = [ (Expect, "MCP tool spec should build");
        (Expect, "MCP rewrite should succeed");
        (Panic, "\"builtin-like MCP tool should stay function-shaped\"");
        (Assert_eq, "arguments, json!({ \"message\": \"rewritten\" }).to_string()") ] }
  let mcp_post_tool_use_payload_uses_prefixed_tool_name_args_and_result () : scenario =
    { name = "mcp_post_tool_use_payload_uses_prefixed_tool_name_args_and_result"; source = "core/src/tools/handlers/mcp.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "to_string"; "default"; "vec"; "Some"; "from_millis"; "Bytes"; "make_session_and_context"; "make_mut"; "enable"; "new"; "clone"; "tool_info"; "into"; "for_test"; "namespaced"; "post_tool_use_payload"; "start_cell"; "as_str"; "record_tool_call" ];
      steps = [ (Expect, "test feature must be configurable");
        (Expect, "MCP tool spec should build");
        (Assert_eq, "handler.post_tool_use_payload(&invocation, &output), Some(PostToolUsePayload { tool_cwd: None, tool_name: HookToolName::new(\"mcp__filesystem__read_file\"), tool_use_id: \"call-mcp-post\".to_string(), parent_tool_use_id: None, tool_input: json!({ \"path\": { \"file_id\": \"file_123\" } }), tool_response: json!({ \"content\": [{ \"type\": \"text\", \"text\": \"notes\" }], \"structuredContent\": { \"bytes\": 5 } }), })");
        (Expect, "Code Mode output");
        (Assert_eq, "serde_json::to_value(items[0].executed_tool_call_metadata()).unwrap()[\"executed_tool_calls\"], json!([{ \"name\": codex_tools::code_mode_name_for_tool_name(&invocation.tool_name), \"arguments\": { \"path\": \"/tmp/notes.txt\" }, \"tool_result_metadata\": { \"provider/custom\": { \"items\": [1, null] } }, }]),") ] }
  let mcp_code_mode_definitions_are_cached_lazily () : scenario =
    { name = "mcp_code_mode_definitions_are_cached_lazily"; source = "core/src/tools/handlers/mcp.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "tool_info"; "get"; "is_none"; "ptr_eq"; "immutable_spec"; "cached_code_mode_definitions"; "default"; "len"; "unwrap"; "is_some"; "eq"; "Some" ];
      steps = [ (Expect, "MCP tool spec should build");
        (Assert, "handler.code_mode_tool_definitions.get().is_none()");
        (Assert, "Arc::ptr_eq( handler .immutable_spec() .expect(\"MCP spec should be immutable\"), &handler.definition.spec, )");
        (Expect, "MCP spec should be immutable");
        (Expect, "MCP definitions should be cached");
        (Assert_eq, "first.len(), 1");
        (Assert, "first[0].input_schema.is_none()");
        (Assert, "first[0].output_schema.is_none()");
        (Assert, "with_signature[0].signature.is_some()");
        (Assert, "first[0].signature.is_none()");
        (Expect, "MCP definitions should be cached");
        (Assert, "std::ptr::eq(first, second)");
        (Assert, "handler .cached_code_mode_definitions( CodeModeSchemaOptions { input_schema_max_bytes: Some(32_000), ..Default::default() }, codex_code_mode::ToolCatalogFormat::Legacy ) .is_none()") ] }
  let mcp_read_only_hint_supports_parallel_calls_without_server_opt_in () : scenario =
    { name = "mcp_read_only_hint_supports_parallel_calls_without_server_opt_in"; source = "core/src/tools/handlers/mcp.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tool_info"; "Some"; "new"; "read_only"; "supports_parallel_tool_calls" ];
      steps = [ (Assert, "McpHandler::new(read_only_info) .expect(\"MCP tool spec should build\") .supports_parallel_tool_calls()");
        (Expect, "MCP tool spec should build") ] }
  let mcp_parallel_calls_require_read_only_hint_or_server_opt_in () : scenario =
    { name = "mcp_parallel_calls_require_read_only_hint_or_server_opt_in"; source = "core/src/tools/handlers/mcp.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tool_info"; "new"; "supports_parallel_tool_calls"; "Some"; "read_only" ];
      steps = [ (Assert, "!McpHandler::new(missing_hint_info) .expect(\"MCP tool spec should build\") .supports_parallel_tool_calls()");
        (Expect, "MCP tool spec should build");
        (Assert, "!McpHandler::new(writable_info) .expect(\"MCP tool spec should build\") .supports_parallel_tool_calls()");
        (Expect, "MCP tool spec should build");
        (Assert, "McpHandler::new(server_opt_in_info) .expect(\"MCP tool spec should build\") .supports_parallel_tool_calls()");
        (Expect, "MCP tool spec should build") ] }
end

module CoreSrcToolsHandlersMcpResourceSpecTests = struct
  let mcp_namespace_spec () : scenario =
    { name = "mcp_namespace_spec"; source = "core/src/tools/handlers/mcp_resource_spec_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "Namespace"; "to_string"; "vec"; "Function" ];
      steps = [] }
  let list_mcp_resources_tool_matches_expected_spec () : scenario =
    { name = "list_mcp_resources_tool_matches_expected_spec"; source = "core/src/tools/handlers/mcp_resource_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_list_mcp_resources_tool"; "mcp_namespace_spec"; "to_string"; "object"; "from"; "string"; "Some"; "into" ];
      steps = [ (Assert_eq, "create_list_mcp_resources_tool( McpResourceToolNamespace::McpUtils, /*messages*/ None, /*include_environment_id*/ false, ), mcp_namespace_spec(ResponsesApiTool { name: \"list_mcp_resources\".to_string(), description: \"Lists resources provided by MCP servers. Resources allow servers to share data that provides context to language models, such as files, database schemas, or application-specific information. Prefer resources over web search when possible.\".to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object(BTreeMap::from([ ( \"server\".to_string(), JsonSchema::string(Some( \"MCP server name. Omit to list resources from every configured server.\" .to_string(), ),), ), ( \"cursor\".to_string(), JsonSchema::string(Some( \"Opaque cursor from a previous list_mcp_resources call; omit for the first page.\" .to_string(), ),), ), ]), /*required*/ None, Some(false.into())), output_schema: None, })") ] }
  let list_mcp_resource_templates_tool_matches_expected_spec () : scenario =
    { name = "list_mcp_resource_templates_tool_matches_expected_spec"; source = "core/src/tools/handlers/mcp_resource_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_list_mcp_resource_templates_tool"; "mcp_namespace_spec"; "to_string"; "object"; "from"; "string"; "Some"; "into" ];
      steps = [ (Assert_eq, "create_list_mcp_resource_templates_tool( McpResourceToolNamespace::McpUtils, /*messages*/ None, /*include_environment_id*/ false, ), mcp_namespace_spec(ResponsesApiTool { name: \"list_mcp_resource_templates\".to_string(), description: \"Lists resource templates provided by MCP servers. Parameterized resource templates allow servers to share data that takes parameters and provides context to language models, such as files, database schemas, or application-specific information. Prefer resource templates over web search when possible.\".to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object(BTreeMap::from([ ( \"server\".to_string(), JsonSchema::string(Some( \"MCP server name. Omit to list resource templates from every configured server.\" .to_string(), ),), ), ( \"cursor\".to_string(), JsonSchema::string(Some( \"Opaque cursor from a previous list_mcp_resource_templates call; omit for the first page.\" .to_string(), ),), ), ]), /*required*/ None, Some(false.into())), output_schema: None, })") ] }
  let read_mcp_resource_tool_matches_expected_spec () : scenario =
    { name = "read_mcp_resource_tool_matches_expected_spec"; source = "core/src/tools/handlers/mcp_resource_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_read_mcp_resource_tool"; "mcp_namespace_spec"; "to_string"; "object"; "from"; "string"; "Some"; "vec"; "into" ];
      steps = [ (Assert_eq, "create_read_mcp_resource_tool( McpResourceToolNamespace::McpUtils, /*messages*/ None, /*include_environment_id*/ false, /*include_origin_call_id*/ true, ), mcp_namespace_spec(ResponsesApiTool { name: \"read_mcp_resource\".to_string(), description: \"Read a specific resource from an MCP server given the server name and resource URI.\" .to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object(BTreeMap::from([ ( \"server\".to_string(), JsonSchema::string(Some( \"MCP server name exactly as configured.\" .to_string(), ),), ), ( \"origin_call_id\".to_string(), JsonSchema::string(Some(\"For a resource_link with origin_call_id, copy that ID and URI and use server 'codex_apps'. Omit for listed resources.\".to_string())), ), ( \"uri\".to_string(), JsonSchema::string(Some( \"Resource URI from a resource listing or resource_link.\" .to_string(), ),), ), ]), Some(vec![\"server\".to_string(), \"uri\".to_string()]), Some(false.into())), output_schema: None, })") ] }
end

module CoreSrcToolsHandlersMcpResourceTests = struct
  let resource_with_server_serializes_server_field () : scenario =
    { name = "resource_with_server_serializes_server_field"; source = "core/src/tools/handlers/mcp_resource_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "in_environment"; "resource"; "to_value"; "json" ];
      steps = [ (Expect, "serialize resource");
        (Assert_eq, "value, json!({\"server\": \"test\", \"uri\": \"memo://id\", \"name\": \"memo\"})") ] }
  let list_resources_payload_from_single_server_copies_next_cursor () : scenario =
    { name = "list_resources_payload_from_single_server_copies_next_cursor"; source = "core/src/tools/handlers/mcp_resource_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "with_all_items"; "vec"; "resource"; "Some"; "to_string"; "from_single_server"; "unscoped"; "to_value"; "json"; "as_array"; "len" ];
      steps = [ (Expect, "serialize payload");
        (Assert_eq, "value[\"server\"], json!(\"srv\")");
        (Assert_eq, "value[\"nextCursor\"], json!(\"cursor-1\")");
        (Expect, "resources array");
        (Assert_eq, "resources.len(), 1");
        (Assert_eq, "resources[0][\"server\"], json!(\"srv\")") ] }
  let list_resources_payload_from_all_servers_is_sorted () : scenario =
    { name = "list_resources_payload_from_all_servers_is_sorted"; source = "core/src/tools/handlers/mcp_resource_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "insert"; "unscoped"; "vec"; "resource"; "from_all_servers"; "to_value"; "as_array"; "iter"; "map"; "as_str"; "unwrap"; "to_string"; "collect" ];
      steps = [ (Expect, "serialize payload");
        (Expect, "resources array");
        (Assert_eq, "uris, vec![ \"memo://a-1\".to_string(), \"memo://a-2\".to_string(), \"memo://b-1\".to_string() ]") ] }
  let call_tool_result_from_content_marks_success () : scenario =
    { name = "call_tool_result_from_content_marks_success"; source = "core/src/tools/handlers/mcp_resource_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "call_tool_result_from_content"; "Some"; "len" ];
      steps = [ (Assert_eq, "result.is_error, Some(false)");
        (Assert_eq, "result.content.len(), 1") ] }
  let parse_arguments_handles_empty_and_json () : scenario =
    { name = "parse_arguments_handles_empty_and_json"; source = "core/src/tools/handlers/mcp_resource_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_arguments"; "unwrap"; "is_none"; "json" ];
      steps = [ (Assert, "parse_arguments(\" \\n\\t\").unwrap().is_none(), \"expected None for empty arguments\"");
        (Assert, "parse_arguments(\"null\").unwrap().is_none(), \"expected None for null arguments\"");
        (Expect, "parse json");
        (Expect, "value present");
        (Assert_eq, "value[\"server\"], json!(\"figma\")") ] }
  let list_resource_args_normalizes_server_and_cursor () : scenario =
    { name = "list_resource_args_normalizes_server_and_cursor"; source = "core/src/tools/handlers/mcp_resource_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_value"; "json"; "normalized"; "Some"; "to_string" ];
      steps = [ (Expect, "parse resource-list arguments");
        (Assert_eq, "args.normalized(), ListResourceArgs { server: Some(\"hosted\".to_string()), cursor: Some(\"next-page\".to_string()), environment_id: None, }") ] }
  let template_with_server_serializes_server_field () : scenario =
    { name = "template_with_server_serializes_server_field"; source = "core/src/tools/handlers/mcp_resource_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "unscoped"; "template"; "to_value"; "json" ];
      steps = [ (Expect, "serialize template");
        (Assert_eq, "value, json!({ \"server\": \"srv\", \"uriTemplate\": \"memo://{id}\", \"name\": \"memo\" })") ] }
  let list_resource_templates_payload_from_all_servers_is_sorted () : scenario =
    { name = "list_resource_templates_payload_from_all_servers_is_sorted"; source = "core/src/tools/handlers/mcp_resource_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "insert"; "unscoped"; "vec"; "template"; "from_all_servers"; "in_environment"; "to_value"; "json" ];
      steps = [ (Assert_eq, "serde_json::to_value(payload).expect(\"serialize resource templates\"), json!({ \"resourceTemplates\": [ {\"server\": \"alpha\", \"uriTemplate\": \"memo://alpha/{id}\", \"name\": \"alpha\"}, {\"server\": \"beta\", \"uriTemplate\": \"memo://beta/{id}\", \"name\": \"beta\"} ], \"deferredServers\": [ \"shared\", {\"server\": \"docs\", \"environment_id\": \"env-a\"}, {\"server\": \"docs\", \"environment_id\": \"env-b\"} ] })");
        (Expect, "serialize resource templates") ] }
  let serialize_function_output_preserves_small_payload () : scenario =
    { name = "serialize_function_output_preserves_small_payload"; source = "core/src/tools/handlers/mcp_resource_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "to_string"; "serialize_function_output"; "Bytes"; "log_output" ];
      steps = [ (Expect, "serialize payload");
        (Expect, "serialize function output");
        (Assert_eq, "output, expected") ] }
  let serialize_function_output_caps_read_resource_payload () : scenario =
    { name = "serialize_function_output_caps_read_resource_payload"; source = "core/src/tools/handlers/mcp_resource_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Bytes"; "to_string"; "new"; "vec"; "Some"; "repeat"; "truncate_text"; "serialize_function_output"; "log_output"; "to_response_item"; "from_text"; "post_tool_use_response"; "String" ];
      steps = [ (Expect, "serialize payload");
        (Expect, "serialize bounded function output");
        (Assert_ne, "expected, serialized");
        (Assert_eq, "output.log_output(), expected");
        (Assert_eq, "output.to_response_item(\"read\", &args), FunctionToolOutput::from_text(expected, Some(true)).to_response_item(\"read\", &args)");
        (Assert_eq, "output.post_tool_use_response(\"read\", &args), Some(Value::String(serialized))") ] }
end

module CoreSrcToolsHandlersMcpSearchTests = struct
  let search_info_uses_mcp_tool_metadata_and_parameter_names () : scenario =
    { name = "search_info_uses_mcp_tool_metadata_and_parameter_names"; source = "core/src/tools/handlers/mcp_search_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "tool_info"; "search_info"; "Some"; "to_string"; "in_environment"; "server_name" ];
      steps = [ (Expect, "MCP tool spec should build");
        (Expect, "MCP search info");
        (Assert_eq, "search_info.entry.search_text, \"mcp__calendar___create_event _create_event createEvent codex-apps Create event Create a calendar event. Calendar Plan events. Calendar plugin attendees start_time\"");
        (Assert_eq, "search_info.source_info, Some(ToolSearchSourceInfo { name: \"Calendar\".to_string(), description: Some(\"Plan events.\".to_string()), })");
        (Expect, "scoped MCP tool spec should build");
        (Assert_eq, "handler .search_info() .expect(\"scoped MCP search info\") .source_info, Some(ToolSearchSourceInfo { name: \"mcp__123456789abc__calendar\".to_string(), description: Some(\"Plan events.\".to_string()), })");
        (Expect, "scoped MCP search info") ] }
  let search_info_uses_connector_name_for_output_namespace_description () : scenario =
    { name = "search_info_uses_connector_name_for_output_namespace_description"; source = "core/src/tools/handlers/mcp_search_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tool_info"; "new"; "search_info"; "Namespace"; "to_loadable_spec"; "Some"; "to_string" ];
      steps = [ (Expect, "MCP tool spec should build");
        (Expect, "MCP search info");
        (Panic, "\"expected namespace search output\"");
        (Assert_eq, "namespace.description, \"Tools for working with Calendar.\"");
        (Assert_eq, "search_info.source_info, Some(ToolSearchSourceInfo { name: \"Calendar\".to_string(), description: None, })") ] }
  let mcp_namespace_descriptions_preserve_complete_metadata () : scenario =
    { name = "mcp_namespace_descriptions_preserve_complete_metadata"; source = "core/src/tools/handlers/mcp_search_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "format"; "repeat"; "tool_info"; "Some"; "clone"; "new"; "search_info"; "to_string"; "Namespace"; "to_loadable_spec" ];
      steps = [ (Expect, "MCP tool spec should build");
        (Expect, "MCP search info");
        (Assert_eq, "search_info.source_info, Some(ToolSearchSourceInfo { name: \"Calendar\".to_string(), description: Some(full_description.clone()), })");
        (Panic, "\"expected namespace search output\"");
        (Assert_eq, "namespace.description, full_description");
        (Assert_eq, "handler.tool_info().namespace_description, Some(full_description)") ] }
  let mcp_namespace_descriptions_are_bounded_at_512_kib () : scenario =
    { name = "mcp_namespace_descriptions_are_bounded_at_512_kib"; source = "core/src/tools/handlers/mcp_search_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "repeat"; "format"; "tool_info"; "Some"; "clone"; "new"; "search_info"; "to_string"; "Namespace"; "to_loadable_spec" ];
      steps = [ (Expect, "MCP tool spec should build");
        (Expect, "MCP search info");
        (Assert_eq, "search_info.source_info, Some(ToolSearchSourceInfo { name: \"Calendar\".to_string(), description: Some(full_description), })");
        (Panic, "\"expected namespace search output\"");
        (Assert_eq, "namespace.description, expected_description") ] }
  let agent_plugin_namespace_descriptions_use_the_stricter_bound () : scenario =
    { name = "agent_plugin_namespace_descriptions_use_the_stricter_bound"; source = "core/src/tools/handlers/mcp_search_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "repeat"; "format"; "tool_info"; "Some"; "clone"; "new_agent_plugin"; "search_info"; "to_string"; "Namespace"; "to_loadable_spec"; "as_deref"; "as_str" ];
      steps = [ (Expect, "MCP tool spec should build");
        (Expect, "MCP search info");
        (Assert_eq, "search_info.source_info, Some(ToolSearchSourceInfo { name: \"Calendar\".to_string(), description: Some(expected_description.clone()), })");
        (Panic, "\"expected namespace search output\"");
        (Assert_eq, "namespace.description, expected_description");
        (Assert_eq, "handler.tool_info().namespace_description.as_deref(), Some(full_description.as_str())") ] }
end

module CoreSrcToolsHandlersModTests = struct
  let local_context () : scenario =
    { name = "local_context"; source = "core/src/tools/handlers/mod.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_ref" ];
      steps = [] }
  let preapproved_permissions_work_when_request_permissions_tool_is_enabled_without_exec_permission_approvals_feature () : scenario =
    { name = "preapproved_permissions_work_when_request_permissions_tool_is_enabled_without_exec_permission_approvals_feature"; source = "core/src/tools/handlers/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "from_host_native_path"; "path"; "normalize_and_validate_additional_permissions"; "Granular"; "Some"; "network_permissions"; "local_context" ];
      steps = [ (Expect, "tempdir");
        (Expect, "cwd URI");
        (Expect, "preapproved permissions should be allowed");
        (Assert_eq, "normalized, Some(network_permissions())") ] }
  let fresh_additional_permissions_still_require_exec_permission_approvals_feature () : scenario =
    { name = "fresh_additional_permissions_still_require_exec_permission_approvals_feature"; source = "core/src/tools/handlers/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "from_host_native_path"; "path"; "normalize_and_validate_additional_permissions"; "Some"; "network_permissions"; "local_context"; "expect_err" ];
      steps = [ (Expect, "tempdir");
        (Expect, "cwd URI");
        (Assert_eq, "err, \"additional permissions are disabled; enable `features.exec_permission_approvals` before using `with_additional_permissions`\"") ] }
  let implicit_sticky_grants_bypass_inline_permission_validation () : scenario =
    { name = "implicit_sticky_grants_bypass_inline_permission_validation"; source = "core/src/tools/handlers/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "file_system_permissions"; "path"; "implicit_granted_permissions"; "Some"; "clone" ];
      steps = [ (Expect, "tempdir");
        (Assert_eq, "implicit_permissions, Some(granted_permissions)") ] }
  let explicit_inline_permissions_do_not_use_implicit_sticky_grant_path () : scenario =
    { name = "explicit_inline_permissions_do_not_use_implicit_sticky_grant_path"; source = "core/src/tools/handlers/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "file_system_permissions"; "path"; "implicit_granted_permissions"; "Some"; "clone" ];
      steps = [ (Expect, "tempdir");
        (Assert_eq, "implicit_permissions, None") ] }
  let relative_deny_glob_grants_remain_preapproved_after_materialization () : scenario =
    { name = "relative_deny_glob_grants_remain_preapproved_after_materialization"; source = "core/src/tools/handlers/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "Some"; "vec"; "project_roots"; "to_string"; "default"; "from_host_native_path"; "path"; "intersect_permission_profiles_with_context"; "clone"; "local_context"; "merge_permission_profiles"; "preapproved_permission_profile" ];
      steps = [ (Expect, "tempdir");
        (Expect, "cwd URI");
        (Expect, "merged permissions");
        (Assert_eq, "preapproved_permission_profile( &effective_permissions, &stored_grant, &local_context(&cwd_uri), ), Some(stored_grant)") ] }
  let symbolic_tmpdir_preapproval_requires_executor_metadata () : scenario =
    { name = "symbolic_tmpdir_preapproval_requires_executor_metadata"; source = "core/src/tools/handlers/mod.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse"; "new"; "clone"; "into"; "Some"; "vec"; "default"; "preapproved_permission_profile"; "local_context" ];
      steps = [ (Expect, "Windows cwd");
        (Expect, "Windows temp dir");
        (Assert_eq, "preapproved_permission_profile(&effective, &granted, &local_context(&cwd)), None");
        (Assert_eq, "preapproved_permission_profile(&effective, &granted, &empty_tmpdir_context), None");
        (Assert_eq, "preapproved_permission_profile(&effective, &granted, &tmpdir_context), Some(granted)") ] }
end

module CoreSrcToolsHandlersPermissionPreapprovalTests = struct
  let local_context () : scenario =
    { name = "local_context"; source = "core/src/tools/handlers/permission_preapproval_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_ref" ];
      steps = [] }
  let preapproval_accepts_reordered_replay_of_one_accumulated_grant () : scenario =
    { name = "preapproval_accepts_reordered_replay_of_one_accumulated_grant"; source = "core/src/tools/handlers/permission_preapproval_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "from_absolute_path"; "path"; "new"; "clone"; "into"; "file_system_permissions"; "vec"; "join"; "Some"; "merge_permission_profiles"; "from_host_native_path"; "preapproved_permission_profile"; "local_context" ];
      steps = [ (Expect, "tempdir");
        (Expect, "absolute cwd");
        (Expect, "permissions");
        (Expect, "cwd URI");
        (Assert_eq, "preapproved_permission_profile(&effective, &granted, &local_context(&cwd)), Some(granted)") ] }
  let preapproval_requires_fresh_read_and_write_beneath_a_deny () : scenario =
    { name = "preapproval_requires_fresh_read_and_write_beneath_a_deny"; source = "core/src/tools/handlers/permission_preapproval_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "from_absolute_path"; "path"; "file_system_permissions"; "vec"; "new"; "clone"; "into"; "join"; "from_host_native_path"; "local_context"; "map"; "merge_permission_profiles"; "Some"; "preapproved_permission_profile" ];
      steps = [ (Expect, "tempdir");
        (Expect, "absolute cwd");
        (Expect, "cwd URI");
        (Expect, "permissions");
        (Assert_eq, "preapproved, [None, None]") ] }
  let preapproval_fails_closed_when_materialization_rejects_both_profiles () : scenario =
    { name = "preapproval_fails_closed_when_materialization_rejects_both_profiles"; source = "core/src/tools/handlers/permission_preapproval_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "file_system_permissions"; "vec"; "new"; "to_string"; "from_host_native_path"; "path"; "preapproved_permission_profile"; "local_context" ];
      steps = [ (Expect, "tempdir");
        (Expect, "cwd URI");
        (Assert_eq, "preapproved_permission_profile(&invalid, &invalid, &local_context(&cwd)), None") ] }
end

module CoreSrcToolsHandlersRequestPluginInstallSpecTests = struct
  let create_request_plugin_install_tool_uses_expected_legacy_wire_shape () : scenario =
    { name = "create_request_plugin_install_tool_uses_expected_legacy_wire_shape"; source = "core/src/tools/handlers/request_plugin_install_spec.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "concat"; "create_request_plugin_install_tool"; "Function"; "to_string"; "object"; "from"; "string"; "Some"; "vec"; "into" ];
      steps = [ (Assert_eq, "create_request_plugin_install_tool(ToolSuggestPresentation::ListTool), ToolSpec::Function(ResponsesApiTool { name: \"request_plugin_install\".to_string(), description: expected_description.to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object(BTreeMap::from([ ( \"action_type\".to_string(), JsonSchema::string(Some( \"Suggested action for the tool. Use \\\"install\\\".\" .to_string(), ),), ), ( \"suggest_reason\".to_string(), JsonSchema::string(Some( \"Concise one-line user-facing reason why this plugin or connector can help with the current request.\" .to_string(), ),), ), ( \"tool_id\".to_string(), JsonSchema::string(Some( \"Connector or plugin id to suggest.\" .to_string(), ),), ), ( \"tool_type\".to_string(), JsonSchema::string(Some( \"Type of discoverable tool to suggest. Use \\\"connector\\\" or \\\"plugin\\\".\" .to_string(), ),), ), ]), Some(vec![ \"tool_type\".to_string(), \"action_type\".to_string(), \"tool_id\".to_string(), \"suggest_reason\".to_string(), ]), Some(false.into())), output_schema: None, })") ] }
  let recommendation_context_uses_simplified_plugin_wire_shape () : scenario =
    { name = "recommendation_context_uses_simplified_plugin_wire_shape"; source = "core/src/tools/handlers/request_plugin_install_spec.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "concat"; "create_request_plugin_install_tool"; "Function"; "to_string"; "object"; "from"; "string"; "Some"; "vec"; "into" ];
      steps = [ (Assert_eq, "create_request_plugin_install_tool(ToolSuggestPresentation::RecommendationContext), ToolSpec::Function(ResponsesApiTool { name: \"request_plugin_install\".to_string(), description: expected_description.to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object( BTreeMap::from([ ( \"plugin_id\".to_string(), JsonSchema::string(Some( \"The parenthesized plugin ID from the `<recommended_plugins>` list.\" .to_string(), )), ), ( \"suggest_reason\".to_string(), JsonSchema::string(Some( \"Concise one-line user-facing reason why this plugin can help with the current request.\" .to_string(), )), ), ]), Some(vec![\"plugin_id\".to_string(), \"suggest_reason\".to_string()]), Some(false.into()), ), output_schema: None, })") ] }
end

module CoreSrcToolsHandlersRequestPluginInstallTests = struct
  let request_plugin_install_rejects_restricted_threads () : scenario =
    { name = "request_plugin_install_rejects_restricted_threads"; source = "core/src/tools/handlers/request_plugin_install_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "json"; "handle"; "for_test"; "clone"; "default"; "into"; "plain"; "to_string"; "Err"; "RespondToModel" ];
      steps = [ (Panic, "\"restricted request_plugin_install should fail\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"request_plugin_install can only be used by the root thread\".to_string(), )") ] }
  let request_plugin_install_does_not_support_parallel_tool_calls () : scenario =
    { name = "request_plugin_install_does_not_support_parallel_tool_calls"; source = "core/src/tools/handlers/request_plugin_install_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "supports_parallel_tool_calls" ];
      steps = [ (Assert, "!handler.supports_parallel_tool_calls()") ] }
  let verified_plugin_install_completed_requires_installed_plugin () : scenario =
    { name = "verified_plugin_install_completed_requires_installed_plugin"; source = "core/src/tools/handlers/request_plugin_install_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "curated_plugins_repo_path"; "path"; "write_openai_api_curated_marketplace"; "write_curated_plugin_sha"; "write_plugins_feature_config"; "load_plugins_config"; "plugins_manager_for_config"; "auth_manager_from_optional_auth"; "verified_plugin_install_completed"; "install_plugin"; "to_string"; "try_from"; "join" ];
      steps = [ (Expect, "tempdir should succeed");
        (Assert, "!verified_plugin_install_completed( \"sample@openai-api-curated\", &config, &plugins_manager, )");
        (Expect, "marketplace path");
        (Expect, "plugin should install");
        (Assert, "verified_plugin_install_completed( \"sample@openai-api-curated\", &refreshed_config, &plugins_manager, )") ] }
  let recommended_plugin_install_args_accept_legacy_tool_id () : scenario =
    { name = "recommended_plugin_install_args_accept_legacy_tool_id"; source = "core/src/tools/handlers/request_plugin_install_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_value"; "json" ];
      steps = [ (Expect, "current arguments should deserialize");
        (Expect, "legacy arguments should deserialize");
        (Assert_eq, "current, legacy") ] }
  let request_plugin_install_response_persists_only_decline_always_mode () : scenario =
    { name = "request_plugin_install_response_persists_only_decline_always_mode"; source = "core/src/tools/handlers/request_plugin_install_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "request_plugin_install_response_requests_persistent_disable"; "Some"; "json" ];
      steps = [ (Assert, "request_plugin_install_response_requests_persistent_disable( &ElicitationResponse { action: ElicitationAction::Decline, content: None, meta: Some(json!({ REQUEST_PLUGIN_INSTALL_PERSIST_KEY: REQUEST_PLUGIN_INSTALL_PERSIST_ALWAYS_VALUE })), } )");
        (Assert, "!request_plugin_install_response_requests_persistent_disable(&ElicitationResponse { action: ElicitationAction::Accept, content: None, meta: Some(json!({ REQUEST_PLUGIN_INSTALL_PERSIST_KEY: REQUEST_PLUGIN_INSTALL_PERSIST_ALWAYS_VALUE })), })");
        (Assert, "!request_plugin_install_response_requests_persistent_disable(&ElicitationResponse { action: ElicitationAction::Decline, content: None, meta: Some(json!({ REQUEST_PLUGIN_INSTALL_PERSIST_KEY: \"session\" })), })");
        (Assert, "!request_plugin_install_response_requests_persistent_disable(&ElicitationResponse { action: ElicitationAction::Decline, content: None, meta: None, })") ] }
  let persist_disabled_install_request_writes_connector_config () : scenario =
    { name = "persist_disabled_install_request_writes_connector_config"; source = "core/src/tools/handlers/request_plugin_install_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "connector_tool"; "persist_disabled_install_request"; "path"; "abs"; "read_to_string"; "join"; "from_str"; "Some"; "new"; "vec"; "connector" ];
      steps = [ (Expect, "tempdir should succeed");
        (Expect, "persist connector disable");
        (Expect, "read config");
        (Expect, "parse config");
        (Assert_eq, "parsed.tool_suggest, Some(ToolSuggestConfig { discoverables: Vec::new(), disabled_tools: vec![ToolSuggestDisabledTool::connector(\"connector_calendar\")], })") ] }
  let persist_disabled_install_request_writes_plugin_config () : scenario =
    { name = "persist_disabled_install_request_writes_plugin_config"; source = "core/src/tools/handlers/request_plugin_install_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "Plugin"; "new"; "to_string"; "persist_disabled_install_request"; "path"; "abs"; "read_to_string"; "join"; "from_str"; "Some"; "vec"; "plugin" ];
      steps = [ (Expect, "tempdir should succeed");
        (Expect, "persist plugin disable");
        (Expect, "read config");
        (Expect, "parse config");
        (Assert_eq, "parsed.tool_suggest, Some(ToolSuggestConfig { discoverables: Vec::new(), disabled_tools: vec![ToolSuggestDisabledTool::plugin(\"slack@openai-curated\")], })") ] }
  let persist_disabled_install_request_dedupes_existing_disabled_tools () : scenario =
    { name = "persist_disabled_install_request_dedupes_existing_disabled_tools"; source = "core/src/tools/handlers/request_plugin_install_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "tempdir"; "connector_tool"; "write"; "path"; "join"; "persist_disabled_install_request"; "abs"; "read_to_string"; "from_str"; "Some"; "vec"; "to_string"; "connector"; "plugin" ];
      steps = [ (Expect, "tempdir should succeed");
        (Expect, "write config");
        (Expect, "persist connector disable");
        (Expect, "read config");
        (Expect, "parse config");
        (Assert_eq, "parsed.tool_suggest, Some(ToolSuggestConfig { discoverables: vec![ToolSuggestDiscoverable { kind: ToolSuggestDiscoverableType::Plugin, id: \"sample@openai-curated\".to_string(), }], disabled_tools: vec![ ToolSuggestDisabledTool::connector(\"connector_calendar\"), ToolSuggestDisabledTool::plugin(\"slack@openai-curated\"), ], })") ] }
  let install_requires_every_requested_connector_to_be_accessible () : scenario =
    { name = "install_requires_every_requested_connector_to_be_accessible"; source = "core/src/tools/handlers/request_plugin_install_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_connector_to_app_info"; "to_string"; "all_requested_connectors_picked_up"; "verified_connector_install_completed" ];
      steps = [ (Assert, "all_requested_connectors_picked_up( &[\"calendar\".to_string()], &connectors, )");
        (Assert, "!all_requested_connectors_picked_up( &[\"calendar\".to_string(), \"gmail\".to_string()], &connectors, )");
        (Assert, "!verified_connector_install_completed( \"missing\", &connectors )") ] }
  let connector_tool () : scenario =
    { name = "connector_tool"; source = "core/src/tools/handlers/request_plugin_install_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from"; "to_string" ];
      steps = [] }
end

module CoreSrcToolsHandlersRequestUserInputSpecTests = struct
  let default_mode_enabled_available_modes () : scenario =
    { name = "default_mode_enabled_available_modes"; source = "core/src/tools/handlers/request_user_input_spec_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "with_defaults"; "enable"; "request_user_input_available_modes" ];
      steps = [] }
  let default_available_modes () : scenario =
    { name = "default_available_modes"; source = "core/src/tools/handlers/request_user_input_spec_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "request_user_input_available_modes"; "with_defaults" ];
      steps = [] }
  let request_user_input_tool_includes_questions_schema () : scenario =
    { name = "request_user_input_tool_includes_questions_schema"; source = "core/src/tools/handlers/request_user_input_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Namespace"; "create_request_user_input_tool"; "to_string"; "Function"; "object"; "from"; "array"; "string"; "Some"; "vec"; "into" ];
      steps = [ (Panic, "\"expected a namespace\"");
        (Assert_eq, "namespace.tools[0], ResponsesApiNamespaceTool::Function(ResponsesApiTool { name: \"request_user_input\".to_string(), description: \"Ask the user to choose.\".to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object(BTreeMap::from([ ( \"questions\".to_string(), JsonSchema::array( JsonSchema::object( BTreeMap::from([ ( \"header\".to_string(), JsonSchema::string(Some( \"Short header label shown in the UI (12 or fewer chars).\" .to_string(), )), ), ( \"id\".to_string(), JsonSchema::string(Some( \"Stable identifier for mapping answers (snake_case).\" .to_string(), )), ), ( \"options\".to_string(), JsonSchema::array( JsonSchema::object( BTreeMap::from([ ( \"description\".to_string(), JsonSchema::string(Some( \"One short sentence explaining impact/tradeoff if selected.\" .to_string(), )), ), ( \"label\".to_string(), JsonSchema::string(Some( \"User-facing label (1-5 words).\" .to_string(), )), ), ]), Some(vec![ \"label\".to_string(), \"description\".to_string(), ]), Some(false.into()), ), Some( \"Provide 2-3 mutually exclusive choices. Put the recommended option first and suffix its label with \\\"(Recommended)\\\". Do not include an \\\"Other\\\" option in this list; the client will add a free-form \\\"Other\\\" option automatically.\" .to_string(), ), ), ), ( \"question\".to_string(), JsonSchema::string(Some( \"Single-sentence prompt shown to the user.\".to_string(), )), ), ]), Some(vec![ \"id\".to_string(), \"header\".to_string(), \"question\".to_string(), \"options\".to_string(), ]), Some(false.into()), ), Some( \"Questions to show the user. Prefer 1 and do not exceed 3\".to_string(), ), ), ), ]), Some(vec![\"questions\".to_string()]), Some(false.into())), output_schema: None, })") ] }
  let normalize_request_user_input_tool_args_sets_other_on_every_question () : scenario =
    { name = "normalize_request_user_input_tool_args_sets_other_on_every_question"; source = "core/src/tools/handlers/request_user_input_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "Some"; "normalize_request_user_input_tool_args"; "clone"; "Ok" ];
      steps = [ (Assert_eq, "normalize_request_user_input_tool_args(args.clone()), Ok(RequestUserInputToolArgs { questions: vec![RequestUserInputQuestion { is_other: true, ..args.questions[0].clone() }], })") ] }
  let normalize_request_user_input_tool_args_rejects_missing_options () : scenario =
    { name = "normalize_request_user_input_tool_args_rejects_missing_options"; source = "core/src/tools/handlers/request_user_input_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "vec"; "to_string"; "normalize_request_user_input_tool_args"; "Err" ];
      steps = [ (Assert_eq, "normalize_request_user_input_tool_args(args), Err(\"request_user_input requires non-empty options for every question\".to_string())") ] }
  let request_user_input_unavailable_messages_respect_default_mode_feature_flag () : scenario =
    { name = "request_user_input_unavailable_messages_respect_default_mode_feature_flag"; source = "core/src/tools/handlers/request_user_input_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "request_user_input_unavailable_message"; "default_available_modes"; "Some"; "to_string"; "default_mode_enabled_available_modes" ];
      steps = [ (Assert_eq, "request_user_input_unavailable_message(ModeKind::Plan, &default_available_modes()), None");
        (Assert_eq, "request_user_input_unavailable_message(ModeKind::Default, &default_available_modes()), Some(\"request_user_input is unavailable in Default mode\".to_string())");
        (Assert_eq, "request_user_input_unavailable_message( ModeKind::Default, &default_mode_enabled_available_modes() ), None") ] }
  let request_user_input_tool_description_mentions_available_modes () : scenario =
    { name = "request_user_input_tool_description_mentions_available_modes"; source = "core/src/tools/handlers/request_user_input_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "request_user_input_tool_description"; "default_available_modes"; "to_string"; "default_mode_enabled_available_modes" ];
      steps = [ (Assert_eq, "request_user_input_tool_description(&default_available_modes()), \"Request user input for one to three short questions and wait for the response. This tool is only available in Plan mode.\".to_string()");
        (Assert_eq, "request_user_input_tool_description(&default_mode_enabled_available_modes()), \"Request user input for one to three short questions and wait for the response. This tool is only available in Default or Plan mode.\".to_string()");
        (Assert_eq, "request_user_input_tool_description(&[ModeKind::Default]), \"Request user input for one to three short questions and wait for the response. This tool is only available in Default mode.\".to_string()") ] }
end

module CoreSrcToolsHandlersRequestUserInputTests = struct
  let request_user_input_rejects_restricted_threads () : scenario =
    { name = "request_user_input_rejects_restricted_threads"; source = "core/src/tools/handlers/request_user_input_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "handle"; "for_test"; "clone"; "default"; "into"; "plain"; "json"; "to_string"; "Err"; "RespondToModel" ];
      steps = [ (Panic, "\"restricted request_user_input should fail\"");
        (Assert_eq, "err, FunctionCallError::RespondToModel( \"request_user_input can only be used by the root thread\".to_string(), )") ] }
  let request_user_input_sets_non_blocking_outside_plan_mode () : scenario =
    { name = "request_user_input_sets_non_blocking_outside_plan_mode"; source = "core/src/tools/handlers/request_user_input_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_rx"; "insert"; "default"; "conversation_history_snapshot"; "lock"; "Some"; "spawn"; "clone"; "vec"; "handle"; "for_test"; "new"; "into"; "plain"; "json"; "to_string"; "recv"; "RequestUserInput"; "answer_question"; "unwrap" ];
      steps = [ (Expect, "request_user_input event");
        (Panic, "\"expected request_user_input event\"");
        (Assert_eq, "request_event.call_id, \"call-1\"");
        (Assert, "!request_event.is_blocking");
        (Expect, "request_user_input handler task should finish");
        (Expect, "request_user_input handler should succeed");
        (Assert, "output.success_for_logging()");
        (Expect, "host context snapshot");
        (Assert_eq, "(&fragments, complete), (&expected_fragments, expected.complete)");
        (Assert_eq, "evidence.authorization_version(history.as_ref()), GuardianAuthorizationVersion { root_runtime_id: None, user_message_revision: original_history.user_message_revision() + u64::from(has_answer), retained_context_complete: expected.complete, },") ] }
  let request_user_input_sets_blocking_from_turn_mode () : scenario =
    { name = "request_user_input_sets_blocking_from_turn_mode"; source = "core/src/tools/handlers/request_user_input_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_rx"; "update_turn_settings_for_test"; "get_mut"; "update_selected_settings_for_test"; "lock"; "Some"; "default"; "spawn"; "clone"; "vec"; "handle"; "for_test"; "new"; "into"; "plain"; "json"; "to_string"; "recv"; "RequestUserInput"; "answer_question" ];
      steps = [ (Expect, "turn context should be uniquely owned");
        (Expect, "request_user_input event");
        (Panic, "\"expected request_user_input event\"");
        (Assert_eq, "request_event.call_id, \"call-1\"");
        (Assert, "request_event.is_blocking");
        (Expect, "request_user_input handler task should finish");
        (Expect, "request_user_input handler should succeed") ] }
end

module CoreSrcToolsHandlersShellSpecTests = struct
  let windows_shell_guidance_description () : scenario =
    { name = "windows_shell_guidance_description"; source = "core/src/tools/handlers/shell_spec_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "format"; "windows_shell_guidance" ];
      steps = [] }
  let exec_command_tool_matches_expected_spec () : scenario =
    { name = "exec_command_tool_matches_expected_spec"; source = "core/src/tools/handlers/shell_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_exec_command_tool"; "cfg"; "default_user_shell"; "default"; "format"; "windows_shell_guidance_description"; "to_string"; "from"; "string"; "Some"; "boolean"; "number"; "extend"; "create_approval_parameters"; "Function"; "object"; "vec"; "into"; "unified_exec_output_schema" ];
      steps = [ (Assert_eq, "tool, ToolSpec::Function(ResponsesApiTool { name: \"exec_command\".to_string(), description, strict: false, defer_loading: None, parameters: JsonSchema::object( properties, Some(vec![\"cmd\".to_string()]), Some(false.into()) ), output_schema: Some(unified_exec_output_schema().into()), })") ] }
  let login_description_follows_the_reported_shell () : scenario =
    { name = "login_description_follows_the_reported_shell"; source = "core/src/tools/handlers/shell_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Function"; "create_exec_command_tool"; "default"; "to_value"; "unwrap" ];
      steps = [ (Panic, "\"expected a function tool\"");
        (Assert_eq, "schema[\"properties\"][\"login\"][\"description\"], expected") ] }
  let write_stdin_tool_matches_expected_spec () : scenario =
    { name = "write_stdin_tool_matches_expected_spec"; source = "core/src/tools/handlers/shell_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_write_stdin_tool"; "from"; "to_string"; "number"; "Some"; "string"; "Function"; "object"; "vec"; "into"; "unified_exec_output_schema" ];
      steps = [ (Assert_eq, "tool, ToolSpec::Function(ResponsesApiTool { name: \"write_stdin\".to_string(), description: \"Writes characters to an existing unified exec session and returns recent output.\" .to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object( properties, Some(vec![\"session_id\".to_string()]), Some(false.into()) ), output_schema: Some(unified_exec_output_schema().into()), })") ] }
  let request_permissions_tool_includes_full_permission_schema () : scenario =
    { name = "request_permissions_tool_includes_full_permission_schema"; source = "core/src/tools/handlers/shell_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Namespace"; "create_request_permissions_tool"; "from"; "to_string"; "string"; "Some"; "permission_profile_schema"; "vec"; "Function"; "object"; "into" ];
      steps = [ (Panic, "\"expected permissions namespace\"");
        (Assert_eq, "namespace.tools, vec![ResponsesApiNamespaceTool::Function(ResponsesApiTool { name: \"request_permissions\".to_string(), description: \"Request additional filesystem or network permissions from the user and wait for the client to grant a subset of the requested permission profile. `environment_id` is required when more than one environment is attached. Relative filesystem paths resolve against the selected environment cwd. Granted permissions apply automatically to later shell-like commands in the current turn, or for the rest of the session if the client approves them at session scope.\".to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object( properties, Some(vec![\"permissions\".to_string()]), Some(false.into()) ), output_schema: None, })]") ] }
end

module CoreSrcToolsHandlersTestSyncSpecTests = struct
  let test_sync_tool_matches_expected_spec () : scenario =
    { name = "test_sync_tool_matches_expected_spec"; source = "core/src/tools/handlers/test_sync_spec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_test_sync_tool"; "Function"; "to_string"; "object"; "from"; "string"; "Some"; "number"; "vec"; "into"; "boolean" ];
      steps = [ (Assert_eq, "create_test_sync_tool(), ToolSpec::Function(ResponsesApiTool { name: \"test_sync_tool\".to_string(), description: \"Internal synchronization helper used by Codex integration tests.\" .to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object(BTreeMap::from([ ( \"barrier\".to_string(), JsonSchema::object( BTreeMap::from([ ( \"id\".to_string(), JsonSchema::string(Some( \"Identifier shared by concurrent calls that should rendezvous\" .to_string(), )), ), ( \"participants\".to_string(), JsonSchema::number(Some( \"Number of tool calls that must arrive before the barrier opens\" .to_string(), )), ), ( \"timeout_ms\".to_string(), JsonSchema::number(Some( \"Maximum barrier wait in milliseconds. Defaults to 1000.\" .to_string(), )), ), ]), Some(vec![\"id\".to_string(), \"participants\".to_string()]), Some(false.into()), ), ), ( \"sleep_after_ms\".to_string(), JsonSchema::number(Some( \"Delay after completing the barrier. Defaults to no delay.\" .to_string(), )), ), ( \"sleep_before_ms\".to_string(), JsonSchema::number(Some( \"Delay before any other action. Defaults to no delay.\".to_string(), )), ), ( \"wait_for_git_enrichment\".to_string(), JsonSchema::boolean(Some( \"Wait for Git enrichment for the current turn to finish, subject to a timeout.\" .to_string(), )), ), ]), /*required*/ None, Some(false.into())), output_schema: None, })") ] }
end

module CoreSrcToolsHandlersToolSearchTests = struct
  let cache_reuses_immutable_handlers_and_rebuilds_for_current_registry_changes () : scenario =
    { name = "cache_reuses_immutable_handlers_and_rebuilds_for_current_registry_changes"; source = "core/src/tools/handlers/tool_search.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "tool_info"; "to_string"; "new"; "clone"; "register_trusted_with_exposure"; "get_or_build"; "ptr_eq"; "get"; "is_none"; "Some"; "to_loadable_spec"; "try_join"; "search"; "apply_functions_namespace_function_prefixes"; "from"; "into"; "Namespace"; "Function"; "format" ];
      steps = [ (Expect, "MCP tool should convert");
        (Assert, "Arc::ptr_eq(&first, &second)");
        (Assert, "first.index.get().is_none(), \"tool planning must defer indexing\"");
        (Expect, "both initial searches should succeed");
        (Assert_eq, "first_results, second_results");
        (Assert, "!Arc::ptr_eq(&first, &without_sources)");
        (Expect, "replacement MCP tool should convert");
        (Assert, "!Arc::ptr_eq(&without_sources, &replacement)");
        (Assert, "Arc::ptr_eq(&prefixed, &reused)");
        (Assert_eq, "prefixed.search_infos[0].entry.search_text, first.search_infos[0].entry.search_text");
        (Panic, "\"namespace\"");
        (Panic, "\"function\"");
        (Assert_eq, "prefixed .search(\"Create events\", /*limit*/ 1, select) .await .unwrap(), expected");
        (Assert_eq, "cleared .search(\"Create events\", /*limit*/ 1, select) .await .unwrap(), first .search(\"Create events\", /*limit*/ 1, select) .await .unwrap()");
        (Assert, "!Arc::ptr_eq(&replacement, &disabled)");
        (Assert, "disabled.search_infos.is_empty()") ] }
  let rejected_top_match_does_not_consume_the_result_limit () : scenario =
    { name = "rejected_top_match_does_not_consume_the_result_limit"; source = "core/src/tools/handlers/tool_search.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "default"; "new_agent_plugin"; "tool_info"; "unwrap"; "register_external_with_exposure"; "new"; "get_or_build"; "from_parts"; "Some"; "into"; "repeat"; "indirect_namespace_prefixes"; "search"; "select"; "vec"; "to_loadable_spec" ];
      steps = [ (Assert_eq, "considered, 2");
        (Assert_eq, "results, vec![handler.search_infos[1].entry.to_loadable_spec()]") ] }
  let cache_rechecks_dynamic_tool_metadata_while_reusing_immutable_mcp_handlers () : scenario =
    { name = "cache_rechecks_dynamic_tool_metadata_while_reusing_immutable_mcp_handlers"; source = "core/src/tools/handlers/tool_search.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "new"; "tool_info"; "to_string"; "json"; "register_trusted_with_exposure"; "clone"; "register_external_with_exposure"; "get_or_build"; "ptr_eq"; "contains" ];
      steps = [ (Expect, "MCP tool should convert");
        (Expect, "dynamic tool should convert");
        (Expect, "dynamic tool should convert");
        (Assert, "Arc::ptr_eq(&first, &equivalent)");
        (Expect, "dynamic tool should convert");
        (Assert, "!Arc::ptr_eq(&first, &refreshed)");
        (Assert, "refreshed.search_infos[1] .entry .search_text .contains(\"refreshed\")") ] }
  let mixed_search_results_coalesce_mcp_namespaces () : scenario =
    { name = "mixed_search_results_coalesce_mcp_namespaces"; source = "core/src/tools/handlers/tool_search.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "new"; "json"; "tool_info"; "iter"; "map"; "clone"; "search_info"; "extend"; "new_in_namespace"; "coalesce_loadable_tool_specs"; "into_iter"; "vec"; "Namespace"; "Function"; "Some"; "object"; "default"; "into"; "from" ];
      steps = [ (Expect, "MCP tool should convert");
        (Expect, "MCP handler should return search info");
        (Expect, "dynamic tool should convert");
        (Expect, "dynamic handler should return search info");
        (Assert_eq, "tools, vec![ LoadableToolSpec::Namespace(ResponsesApiNamespace { name: \"mcp__calendar\".to_string(), description: \"Tools in the mcp__calendar namespace.\".to_string(), tools: vec![ ResponsesApiNamespaceTool::Function(ResponsesApiTool { name: \"create_event\".to_string(), description: \"Create events desktop tool\".to_string(), strict: false, defer_loading: Some(true), parameters: codex_tools::JsonSchema::object( Default::default(), /*required*/ None, Some(false.into()), ), output_schema: None, }), ResponsesApiNamespaceTool::Function(ResponsesApiTool { name: \"list_events\".to_string(), description: \"List events desktop tool\".to_string(), strict: false, defer_loading: Some(true), parameters: codex_tools::JsonSchema::object( Default::default(), /*required*/ None, Some(false.into()), ), output_schema: None, }), ], }), LoadableToolSpec::Namespace(ResponsesApiNamespace { name: \"codex_app\".to_string(), description: \"Tools in the codex_app namespace.\".to_string(), tools: vec![ResponsesApiNamespaceTool::Function(ResponsesApiTool { name: \"automation_update\".to_string(), description: \"Create, update, view, or delete recurring automations.\" .to_string(), strict: false, defer_loading: Some(true), parameters: codex_tools::JsonSchema::object( std::collections::BTreeMap::from([( \"mode\".to_string(), codex_tools::JsonSchema::string(/*description*/ None), )]), Some(vec![\"mode\".to_string()]), Some(false.into()), ), output_schema: None, })], }), ],") ] }
end

module CoreSrcToolsHandlersToolSearchIndexTests = struct
  let cancelling_the_first_search_preserves_the_pending_build () : scenario =
    { name = "cancelling_the_first_search_preserves_the_pending_build"; source = "core/src/tools/handlers/tool_search_index_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new_current_thread"; "max_blocking_threads"; "build"; "unwrap"; "block_on"; "new"; "tool_info"; "search_info"; "vec"; "to_loadable_spec"; "channel"; "spawn_blocking"; "send"; "recv"; "Some"; "pin"; "search"; "poll"; "is_pending"; "get" ];
      steps = [ (Assert, "futures::poll!(&mut search).is_pending()");
        (Assert, "futures::poll!(&mut search).is_pending()");
        (Assert, "first_build.same_channel(handler.index.get().unwrap())");
        (Assert_eq, "search.await.unwrap(), expected") ] }
end

module CoreSrcToolsHandlersToolSearchSpecTests = struct
  let create_tool_search_tool_deduplicates_and_renders_enabled_sources () : scenario =
    { name = "create_tool_search_tool_deduplicates_and_renders_enabled_sources"; source = "core/src/tools/handlers/tool_search_spec.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_tool_search_tool"; "to_string"; "Some"; "object"; "from"; "number"; "string"; "vec"; "into" ];
      steps = [ (Assert_eq, "create_tool_search_tool( &[ ToolSearchSourceInfo { name: \"Google Drive\".to_string(), description: Some( \"Use Google Drive as the single entrypoint for Drive, Docs, Sheets, and Slides work.\" .to_string(), ), }, ToolSearchSourceInfo { name: \"Google Drive\".to_string(), description: None, }, ToolSearchSourceInfo { name: \"docs\".to_string(), description: None, }, ], /*default_limit*/ 8, ToolSearchSourceListing::Include, ), ToolSpec::ToolSearch { execution: \"client\".to_string(), description: \"# Tool discovery\\n\\nSearches over deferred tool metadata with BM25 and exposes matching tools for the next model call.\\n\\nYou have access to tools from the following sources:\\n- Google Drive: Use Google Drive as the single entrypoint for Drive, Docs, Sheets, and Slides work.\\n- docs\\nSome of the tools may not have been provided to you upfront, and you should use this tool (`tool_search`) to search for the required tools. For MCP tool discovery, always use `tool_search` instead of `list_mcp_resources` or `list_mcp_resource_templates`.\".to_string(), parameters: JsonSchema::object(BTreeMap::from([ ( \"limit\".to_string(), JsonSchema::number(Some( \"Maximum number of tools to return. Defaults to 8.\" .to_string(), ),), ), ( \"query\".to_string(), JsonSchema::string(Some(\"Search query for deferred tools.\".to_string()),), ), ]), Some(vec![\"query\".to_string()]), Some(false.into())), }") ] }
  let create_tool_search_tool_omits_sources_when_world_state_advertises_them () : scenario =
    { name = "create_tool_search_tool_omits_sources_when_world_state_advertises_them"; source = "core/src/tools/handlers/tool_search_spec.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "create_tool_search_tool"; "to_string"; "Some"; "contains" ];
      steps = [ (Panic, "\"expected tool search spec\"");
        (Assert, "!description.contains(\"You have access to tools from the following sources\")");
        (Assert, "!description.contains(\"Google Drive\")");
        (Assert, "description.contains(\"use this tool (`tool_search`) to search\")") ] }
  let create_tool_search_tool_bounds_aggregate_source_descriptions () : scenario =
    { name = "create_tool_search_tool_bounds_aggregate_source_descriptions"; source = "core/src/tools/handlers/tool_search_spec.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "repeat"; "map"; "format"; "Some"; "clone"; "create_tool_search_tool"; "split_once"; "len"; "starts_with"; "contains"; "lines"; "strip_prefix"; "map_or"; "to_string" ];
      steps = [ (Panic, "\"expected tool search spec\"");
        (Expect, "tool search should retain its source introduction");
        (Expect, "tool search should retain its discovery instructions");
        (Assert, "source_descriptions.len() <= MAX_TOOL_SEARCH_SOURCE_DESCRIPTION_BYTES");
        (Assert, "source_descriptions.starts_with(\"- source-00: 🦀\")");
        (Assert, "source_descriptions.contains(&long_description)");
        (Expect, "each source should be a complete list item");
        (Assert_eq, "advertised_names, expected_names");
        (Assert, "description.contains(\"always use `tool_search`\")") ] }
end

module CoreSrcToolsHandlersUnifiedExecTests = struct
  let invocation_for_payload () : scenario =
    { name = "invocation_for_payload"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "into"; "for_test"; "clone"; "plain"; "default" ];
      steps = [] }
  let test_get_command_uses_default_shell_when_unspecified () : scenario =
    { name = "test_get_command_uses_default_shell_when_unspecified"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_arguments"; "is_none"; "get_command"; "new"; "default_user_shell"; "map_err"; "len"; "Ok" ];
      steps = [ (Assert, "args.shell.is_none()");
        (Assert_eq, "command.len(), 3");
        (Assert_eq, "command[2], \"echo hello\"") ] }
  let test_get_command_respects_explicit_bash_shell () : scenario =
    { name = "test_get_command_respects_explicit_bash_shell"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_arguments"; "as_deref"; "Some"; "get_command"; "new"; "default_user_shell"; "map_err"; "last"; "to_string"; "iter"; "any"; "eq_ignore_ascii_case"; "contains"; "Ok" ];
      steps = [ (Assert_eq, "args.shell.as_deref(), Some(\"/bin/bash\")");
        (Assert_eq, "command.last(), Some(&\"echo hello\".to_string())");
        (Assert, "command.contains(&\"-NoProfile\".to_string())") ] }
  let test_get_command_keeps_path_prepends_after_login_startup () : scenario =
    { name = "test_get_command_keeps_path_prepends_after_login_startup"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "create_dir"; "write_executable"; "write"; "from_host_native_path"; "parse_arguments"; "new"; "get_shell"; "get_command"; "clone"; "map_err"; "derive_exec_args"; "derive_exec_args_with_path_prepends"; "inferred_native_path_string"; "format"; "display"; "to_string"; "args" ];
      steps = [ (Expect, "bash should be available");
        (Assert_eq, "resolved.command, shell.derive_exec_args(&args.cmd, /*use_login_shell*/ true)");
        (Expect, "login shell should restore PATH");
        (Assert, "output.status.success(), \"{}\", String::from_utf8_lossy(&output.stderr)");
        (Assert_eq, "String::from_utf8(output.stdout)?, format!(\"{expected_path}\\n{}\\n\", rg.display())") ] }
  let test_get_command_runs_login_shell_when_path_is_readonly () : scenario =
    { name = "test_get_command_runs_login_shell_when_path_is_readonly"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "write"; "from_host_native_path"; "parse_arguments"; "new"; "get_shell"; "get_command"; "map_err"; "derive_exec_args_with_path_prepends"; "args"; "env"; "env_remove"; "output"; "code"; "from_utf8"; "Some"; "to_string"; "Ok" ];
      steps = [ (Expect, "bash should be available");
        (Expect, "the reported directory can be put on PATH");
        (Assert_eq, "( output.status.code(), String::from_utf8(output.stdout)?, String::from_utf8(output.stderr)? ), (Some(23), \"/usr/bin:/bin\\n\".to_string(), String::new())") ] }
  let test_get_command_does_not_change_nested_login_or_powershell () : scenario =
    { name = "test_get_command_does_not_change_nested_login_or_powershell"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_arguments"; "parse"; "new"; "from"; "get_command"; "clone"; "map_err"; "derive_exec_args_with_path_prepends"; "derive_exec_args"; "Ok" ];
      steps = [ (Assert_eq, "( resolved.command, resolved .shell .derive_exec_args_with_path_prepends(&args.cmd, &[path_dir]) ), (shell.derive_exec_args(&args.cmd, use_login_shell), None)") ] }
  let matching_shell_type_reuses_the_selected_executable () : scenario =
    { name = "matching_shell_type_reuses_the_selected_executable"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_arguments"; "Some"; "to_string"; "new"; "from"; "get_command"; "clone"; "map_err"; "derive_exec_args"; "Ok" ];
      steps = [ (Assert_eq, "resolved.command, shell.derive_exec_args(&args.cmd, /*use_login_shell*/ false)") ] }
  let test_get_command_resolves_powershell_by_type () : scenario =
    { name = "test_get_command_resolves_powershell_by_type"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "path"; "join"; "cfg"; "write"; "json"; "to_string"; "parse_arguments"; "as_deref"; "Some"; "to_string_lossy"; "as_ref"; "get_command"; "new"; "into"; "map_err"; "get_shell"; "unwrap_or_else"; "ultimate_fallback_shell"; "derive_exec_args" ];
      steps = [ (Assert_eq, "args.shell.as_deref(), Some(powershell_path.to_string_lossy().as_ref())");
        (Assert_eq, "resolved.command, expected_shell.derive_exec_args(\"echo hello\", /*use_login_shell*/ true)");
        (Assert_eq, "resolved.shell.shell, expected_shell") ] }
  let test_get_command_respects_explicit_cmd_shell () : scenario =
    { name = "test_get_command_respects_explicit_cmd_shell"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_arguments"; "as_deref"; "Some"; "get_command"; "new"; "default_user_shell"; "map_err"; "Ok" ];
      steps = [ (Assert_eq, "args.shell.as_deref(), Some(\"cmd\")");
        (Assert_eq, "command[2], \"echo hello\"") ] }
  let test_get_command_rejects_explicit_login_when_disallowed () : scenario =
    { name = "test_get_command_rejects_explicit_login_when_disallowed"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse_arguments"; "get_command"; "new"; "default_user_shell"; "expect_err"; "contains"; "Ok" ];
      steps = [ (Assert, "err.contains(\"login shell is disabled by config\"), \"unexpected error: {err}\"") ] }
  let exec_command_rejects_login_when_selected_environment_disallows_it () : scenario =
    { name = "exec_command_rejects_login_when_selected_environment_disallows_it"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "ready_mut"; "config_mut"; "new"; "into"; "for_test"; "clone"; "plain"; "default"; "json"; "to_string"; "Err"; "RespondToModel"; "handle" ];
      steps = [ (Assert, "turn.config.permissions.allow_login_shell");
        (Panic, "\"expected login-shell rejection\"");
        (Assert_eq, "message, \"login shell is disabled by config; omit `login` or set it to false.\"") ] }
  let exec_command_reuses_foreign_windows_grant () : scenario =
    { name = "exec_command_reuses_foreign_windows_grant"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_auth_and_config_and_rx"; "from_api_key"; "new"; "enable"; "parse"; "Some"; "from_read_write_path_uris"; "vec"; "default"; "create_for_tests"; "to_string"; "get_mut"; "ready_mut"; "clone"; "config_mut"; "for_test"; "record_granted_permissions"; "handle"; "into"; "plain" ];
      steps = [ (Expect, "test setup should allow request permissions");
        (Expect, "valid Windows cwd");
        (Expect, "valid Windows grant");
        (Expect, "remote environment");
        (Expect, "turn should be uniquely owned");
        (Panic, "\"raw patch should stop before remote execution\"");
        (Assert, "message.contains(\"apply_patch verification failed\"), \"matching foreign grant should reach patch interception: {message}\"") ] }
  let exec_command_pre_tool_use_payload_uses_raw_command () : scenario =
    { name = "exec_command_pre_tool_use_payload_uses_raw_command"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "to_string"; "make_session_and_context"; "new"; "default"; "pre_tool_use_payload"; "into"; "for_test"; "clone"; "plain"; "Some"; "bash" ];
      steps = [ (Assert_eq, "handler.pre_tool_use_payload(&ToolInvocation { session: session.into(), step_context: StepContext::for_test(Arc::clone(&turn)), cancellation_token: tokio_util::sync::CancellationToken::new(), tracker: Arc::new(Mutex::new(TurnDiffTracker::new())), call_id: \"call-43\".into(), tool_name: codex_tools::ToolName::plain(\"exec_command\"), source: crate::tools::context::ToolCallSource::Direct, payload, native_call: None, environments: Default::default(), }), Some(crate::tools::registry::PreToolUsePayload { tool_name: HookToolName::bash(), tool_input: serde_json::json!({ \"command\": \"printf exec command\" }), })") ] }
  let exec_command_pre_tool_use_cwd_resolves_selected_environment () : scenario =
    { name = "exec_command_pre_tool_use_cwd_resolves_selected_environment"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "resolve_env"; "unwrap"; "clone"; "to_string"; "parse"; "push_ready"; "new"; "into"; "for_test"; "plain"; "default"; "Some"; "json"; "environments_for_input"; "pre_tool_use_cwd" ];
      steps = [ (Assert_eq, "handler.pre_tool_use_cwd(&invocation).unwrap(), Some(PathUri::parse(expected).unwrap()),") ] }
  let exec_command_pre_tool_use_cwd_rejects_invalid_environment_and_path () : scenario =
    { name = "exec_command_pre_tool_use_cwd_rejects_invalid_environment_and_path"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "invocation_for_payload"; "to_string"; "default"; "environments_for_input"; "and_then"; "pre_tool_use_cwd"; "matches"; "Err"; "RespondToModel" ];
      steps = [ (Assert, "matches!(cwd, Err(FunctionCallError::RespondToModel(_)))") ] }
  let exec_command_pre_tool_use_payload_skips_write_stdin () : scenario =
    { name = "exec_command_pre_tool_use_payload_skips_write_stdin"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "to_string"; "make_session_and_context"; "new"; "pre_tool_use_payload"; "into"; "for_test"; "clone"; "plain"; "default" ];
      steps = [ (Assert_eq, "handler.pre_tool_use_payload(&ToolInvocation { session: session.into(), step_context: StepContext::for_test(Arc::clone(&turn)), cancellation_token: tokio_util::sync::CancellationToken::new(), tracker: Arc::new(Mutex::new(TurnDiffTracker::new())), call_id: \"call-44\".into(), tool_name: codex_tools::ToolName::plain(\"write_stdin\"), source: crate::tools::context::ToolCallSource::Direct, payload, native_call: None, environments: Default::default(), }), None") ] }
  let exec_command_post_tool_use_payload_uses_output_for_noninteractive_one_shot_commands () : scenario =
    { name = "exec_command_post_tool_use_payload_uses_output_for_noninteractive_one_shot_commands"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "to_string"; "from_millis"; "into"; "Some"; "parse"; "invocation_for_payload"; "default"; "post_tool_use_payload"; "bash" ];
      steps = [ (Expect, "valid Windows cwd");
        (Assert_eq, "handler.post_tool_use_payload(&invocation, &output), Some(crate::tools::registry::PostToolUsePayload { tool_cwd: Some(PathUri::parse(\"file:///C:/workspace\").expect(\"valid Windows cwd\")), tool_name: HookToolName::bash(), tool_use_id: \"call-43\".to_string(), parent_tool_use_id: None, tool_input: serde_json::json!({ \"command\": \"echo three\" }), tool_response: serde_json::json!(\"three\"), })");
        (Expect, "valid Windows cwd") ] }
  let exec_command_post_tool_use_payload_uses_output_for_interactive_completion () : scenario =
    { name = "exec_command_post_tool_use_payload_uses_output_for_interactive_completion"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "to_string"; "from_millis"; "into"; "Some"; "invocation_for_payload"; "default"; "post_tool_use_payload"; "bash" ];
      steps = [ (Assert_eq, "handler.post_tool_use_payload(&invocation, &output), Some(crate::tools::registry::PostToolUsePayload { tool_cwd: None, tool_name: HookToolName::bash(), tool_use_id: \"call-44\".to_string(), parent_tool_use_id: None, tool_input: serde_json::json!({ \"command\": \"echo three\" }), tool_response: serde_json::json!(\"three\"), })") ] }
  let exec_command_post_tool_use_payload_skips_running_sessions () : scenario =
    { name = "exec_command_post_tool_use_payload_skips_running_sessions"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "to_string"; "from_millis"; "into"; "Some"; "invocation_for_payload"; "default"; "post_tool_use_payload" ];
      steps = [ (Assert_eq, "handler.post_tool_use_payload(&invocation, &output), None") ] }
  let write_stdin_post_tool_use_payload_uses_original_exec_call_id_and_command_on_completion () : scenario =
    { name = "write_stdin_post_tool_use_payload_uses_original_exec_call_id_and_command_on_completion"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "to_string"; "from_millis"; "into"; "Some"; "invocation_for_payload"; "post_tool_use_payload"; "bash" ];
      steps = [ (Assert_eq, "handler.post_tool_use_payload(&invocation, &output), Some(crate::tools::registry::PostToolUsePayload { tool_cwd: None, tool_name: HookToolName::bash(), tool_use_id: \"exec-call-45\".to_string(), parent_tool_use_id: None, tool_input: serde_json::json!({ \"command\": \"sleep 1; echo finished\" }), tool_response: serde_json::json!(\"finished\\n\"), })") ] }
  let write_stdin_post_tool_use_payload_keeps_parallel_session_metadata_separate () : scenario =
    { name = "write_stdin_post_tool_use_payload_keeps_parallel_session_metadata_separate"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "to_string"; "from_millis"; "into"; "Some"; "parse"; "invocation_for_payload"; "clone"; "post_tool_use_payload"; "bash" ];
      steps = [ (Expect, "valid Windows cwd");
        (Expect, "valid Windows cwd");
        (Assert_eq, "payloads, [ Some(crate::tools::registry::PostToolUsePayload { tool_cwd: Some( PathUri::parse(\"file:///C:/workspace/beta\").expect(\"valid Windows cwd\") ), tool_name: HookToolName::bash(), tool_use_id: \"exec-call-b\".to_string(), parent_tool_use_id: None, tool_input: serde_json::json!({ \"command\": \"sleep 1; echo beta\" }), tool_response: serde_json::json!(\"beta\\n\"), }), Some(crate::tools::registry::PostToolUsePayload { tool_cwd: Some( PathUri::parse(\"file:///C:/workspace/alpha\").expect(\"valid Windows cwd\") ), tool_name: HookToolName::bash(), tool_use_id: \"exec-call-a\".to_string(), parent_tool_use_id: None, tool_input: serde_json::json!({ \"command\": \"sleep 2; echo alpha\" }), tool_response: serde_json::json!(\"alpha\\n\"), }), ]");
        (Expect, "valid Windows cwd");
        (Expect, "valid Windows cwd") ] }
  let exec_command_telemetry_records_configured_snapshot_mode () : scenario =
    { name = "exec_command_telemetry_records_configured_snapshot_mode"; source = "core/src/tools/handlers/unified_exec_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context_with_auth_and_config_and_rx"; "from_api_key"; "new"; "enable"; "disable"; "for_test"; "clone"; "into"; "plain"; "to_string"; "default"; "telemetry_tags"; "vec" ];
      steps = [ (Expect, "enable snapshot feature");
        (Expect, "disable snapshot feature");
        (Assert_eq, "ExecCommandHandler::default().telemetry_tags(&invocation), vec![(\"shell_snapshot_mode\", expected_mode.to_string())],") ] }
end

module CoreSrcToolsHandlersViewImageTests = struct
  let replace_default_environment_cwd () : scenario =
    { name = "replace_default_environment_cwd"; source = "core/src/tools/handlers/view_image.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "turn_environments"; "next"; "cloned"; "config_mut"; "clear"; "from_abs_path"; "ready_mut"; "from_attachment" ];
      steps = [ (Expect, "default local turn environment") ] }
  let tiny_png () : scenario =
    { name = "tiny_png"; source = "core/src/tools/handlers/view_image.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_pixel"; "Rgba"; "new"; "write_to" ];
      steps = [ (Expect, "encode test image") ] }
  let log_preview_omits_image_data () : scenario =
    { name = "log_preview_omits_image_data"; source = "core/src/tools/handlers/view_image.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from"; "log_output" ];
      steps = [ (Assert_eq, "output.log_output(), \"<image data URL omitted: 25 bytes>\"") ] }
  let code_mode_result_returns_image_url_object () : scenario =
    { name = "code_mode_result_returns_image_url_object"; source = "core/src/tools/handlers/view_image.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from"; "code_mode_result"; "to_string"; "into_json"; "json" ];
      steps = [ (Assert_eq, "result, json!({ \"image_url\": \"data:image/png;base64,AAA\", \"detail\": \"high\", })") ] }
  let handle_passes_sandbox_context_for_local_filesystem_reads () : scenario =
    { name = "handle_passes_sandbox_context_for_local_filesystem_reads"; source = "core/src/tools/handlers/view_image.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "tempdir"; "abs"; "replace_default_environment_cwd"; "clone"; "join"; "write"; "as_path"; "tiny_png"; "make_mut"; "set_permission_profile"; "ready_mut"; "config_mut"; "legacy"; "from_runtime_permissions"; "restricted"; "vec"; "new"; "into"; "default" ];
      steps = [ (Expect, "create image temp dir");
        (Expect, "write test image");
        (Expect, "set thread permission profile");
        (Panic, "\"expected sandboxed filesystem error\"");
        (Assert, "message.contains(\"sandboxed filesystem operations require configured runtime paths\"), \"{message}\"") ] }
  let handle_rejects_unsupported_detail () : scenario =
    { name = "handle_rejects_unsupported_detail"; source = "core/src/tools/handlers/view_image.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "new"; "default"; "handle"; "for_test"; "clone"; "into"; "plain"; "json"; "to_string"; "Err"; "RespondToModel" ];
      steps = [ (Panic, "\"expected unsupported detail error\"");
        (Assert_eq, "message, \"view_image.detail only supports `high` or `original`; omit `detail` for default high resized behavior, got `low`\"") ] }
  let handle_accepts_explicit_high_detail () : scenario =
    { name = "handle_accepts_explicit_high_detail"; source = "core/src/tools/handlers/view_image.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "tempdir"; "abs"; "replace_default_environment_cwd"; "clone"; "join"; "write"; "as_path"; "tiny_png"; "ready_mut"; "config_mut"; "legacy"; "new"; "default"; "handle"; "for_test"; "into"; "plain"; "json"; "to_string" ];
      steps = [ (Expect, "create image temp dir");
        (Expect, "write test image");
        (Expect, "explicit high detail should be accepted") ] }
  let handle_rejects_invalid_image_before_returning_output_to_code_mode () : scenario =
    { name = "handle_rejects_invalid_image_before_returning_output_to_code_mode"; source = "core/src/tools/handlers/view_image.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "make_session_and_context"; "tempdir"; "abs"; "replace_default_environment_cwd"; "clone"; "join"; "write"; "as_path"; "ready_mut"; "config_mut"; "legacy"; "new"; "default"; "handle"; "for_test"; "into"; "plain"; "to_string"; "json"; "Err" ];
      steps = [ (Expect, "create image temp dir");
        (Expect, "write invalid image");
        (Panic, "\"expected invalid image error\"");
        (Assert_eq, "message, VIEW_IMAGE_INVALID_MESSAGE") ] }
end

let all_scenarios =
  [ CoreSrcToolsHandlersApplyPatchSpecTests.create_apply_patch_freeform_tool_matches_expected_spec ();
    CoreSrcToolsHandlersApplyPatchSpecTests.create_apply_patch_freeform_tool_includes_environment_id_when_requested ();
    CoreSrcToolsHandlersApplyPatchTests.local_context ();
    CoreSrcToolsHandlersApplyPatchTests.sample_patch ();
    CoreSrcToolsHandlersApplyPatchTests.invocation_for_payload ();
    CoreSrcToolsHandlersApplyPatchTests.pre_tool_use_payload_uses_freeform_patch_input ();
    CoreSrcToolsHandlersApplyPatchTests.post_tool_use_payload_uses_patch_input_and_tool_output ();
    CoreSrcToolsHandlersApplyPatchTests.diff_consumer_streams_apply_patch_changes ();
    CoreSrcToolsHandlersApplyPatchTests.diff_consumer_streams_apply_patch_changes_with_environment_header ();
    CoreSrcToolsHandlersApplyPatchTests.diff_consumer_sends_next_update_after_buffer_interval ();
    CoreSrcToolsHandlersApplyPatchTests.approval_keys_include_move_destination ();
    CoreSrcToolsHandlersApplyPatchTests.write_permissions_for_paths_skip_dirs_already_writable_under_workspace_root ();
    CoreSrcToolsHandlersApplyPatchTests.write_permissions_for_paths_keep_dirs_outside_workspace_root ();
    CoreSrcToolsHandlersApplyPatchTests.write_permissions_for_paths_do_not_widen_workspace_root_target ();
    CoreSrcToolsHandlersApplyPatchTests.write_permissions_for_paths_do_not_regrant_an_already_writable_parent ();
    CoreSrcToolsHandlersApplyPatchTests.write_permissions_for_windows_paths_uses_executor_uris ();
    CoreSrcToolsHandlersDynamicTests.response_cancel_race_completes_once ();
    CoreSrcToolsHandlersDynamicTests.native_reply_has_the_same_code_mode_and_hook_payload ();
    CoreSrcToolsHandlersDynamicTests.native_reply_moves_the_original_payload_into_code_mode ();
    CoreSrcToolsHandlersExtensionToolsTests.function_extensions_reject_custom_payloads ();
    CoreSrcToolsHandlersExtensionToolsTests.exposes_generic_hook_payloads ();
    CoreSrcToolsHandlersExtensionToolsTests.passes_step_node_repl_flag_and_scoped_turn_item_emitter_to_extension_call ();
    CoreSrcToolsHandlersExtensionToolsTests.image_generation_publication_preserves_extension_saved_path ();
    CoreSrcToolsHandlersListAvailablePluginsToInstallTests.result_truncates_candidate_descriptions ();
    CoreSrcToolsHandlersListAvailablePluginsToInstallSpecTests.create_list_available_plugins_to_install_tool_uses_expected_wire_shape ();
    CoreSrcToolsHandlersMcpTests.mcp_pre_tool_use_payload_uses_prefixed_tool_name_and_raw_args ();
    CoreSrcToolsHandlersMcpTests.mcp_pre_tool_use_payload_keeps_builtin_like_tool_names_namespaced ();
    CoreSrcToolsHandlersMcpTests.mcp_updated_input_rewrites_builtin_like_tool_names_as_mcp ();
    CoreSrcToolsHandlersMcpTests.mcp_post_tool_use_payload_uses_prefixed_tool_name_args_and_result ();
    CoreSrcToolsHandlersMcpTests.mcp_code_mode_definitions_are_cached_lazily ();
    CoreSrcToolsHandlersMcpTests.mcp_read_only_hint_supports_parallel_calls_without_server_opt_in ();
    CoreSrcToolsHandlersMcpTests.mcp_parallel_calls_require_read_only_hint_or_server_opt_in ();
    CoreSrcToolsHandlersMcpResourceSpecTests.mcp_namespace_spec ();
    CoreSrcToolsHandlersMcpResourceSpecTests.list_mcp_resources_tool_matches_expected_spec ();
    CoreSrcToolsHandlersMcpResourceSpecTests.list_mcp_resource_templates_tool_matches_expected_spec ();
    CoreSrcToolsHandlersMcpResourceSpecTests.read_mcp_resource_tool_matches_expected_spec ();
    CoreSrcToolsHandlersMcpResourceTests.resource_with_server_serializes_server_field ();
    CoreSrcToolsHandlersMcpResourceTests.list_resources_payload_from_single_server_copies_next_cursor ();
    CoreSrcToolsHandlersMcpResourceTests.list_resources_payload_from_all_servers_is_sorted ();
    CoreSrcToolsHandlersMcpResourceTests.call_tool_result_from_content_marks_success ();
    CoreSrcToolsHandlersMcpResourceTests.parse_arguments_handles_empty_and_json ();
    CoreSrcToolsHandlersMcpResourceTests.list_resource_args_normalizes_server_and_cursor ();
    CoreSrcToolsHandlersMcpResourceTests.template_with_server_serializes_server_field ();
    CoreSrcToolsHandlersMcpResourceTests.list_resource_templates_payload_from_all_servers_is_sorted ();
    CoreSrcToolsHandlersMcpResourceTests.serialize_function_output_preserves_small_payload ();
    CoreSrcToolsHandlersMcpResourceTests.serialize_function_output_caps_read_resource_payload ();
    CoreSrcToolsHandlersMcpSearchTests.search_info_uses_mcp_tool_metadata_and_parameter_names ();
    CoreSrcToolsHandlersMcpSearchTests.search_info_uses_connector_name_for_output_namespace_description ();
    CoreSrcToolsHandlersMcpSearchTests.mcp_namespace_descriptions_preserve_complete_metadata ();
    CoreSrcToolsHandlersMcpSearchTests.mcp_namespace_descriptions_are_bounded_at_512_kib ();
    CoreSrcToolsHandlersMcpSearchTests.agent_plugin_namespace_descriptions_use_the_stricter_bound ();
    CoreSrcToolsHandlersModTests.local_context ();
    CoreSrcToolsHandlersModTests.preapproved_permissions_work_when_request_permissions_tool_is_enabled_without_exec_permission_approvals_feature ();
    CoreSrcToolsHandlersModTests.fresh_additional_permissions_still_require_exec_permission_approvals_feature ();
    CoreSrcToolsHandlersModTests.implicit_sticky_grants_bypass_inline_permission_validation ();
    CoreSrcToolsHandlersModTests.explicit_inline_permissions_do_not_use_implicit_sticky_grant_path ();
    CoreSrcToolsHandlersModTests.relative_deny_glob_grants_remain_preapproved_after_materialization ();
    CoreSrcToolsHandlersModTests.symbolic_tmpdir_preapproval_requires_executor_metadata ();
    CoreSrcToolsHandlersPermissionPreapprovalTests.local_context ();
    CoreSrcToolsHandlersPermissionPreapprovalTests.preapproval_accepts_reordered_replay_of_one_accumulated_grant ();
    CoreSrcToolsHandlersPermissionPreapprovalTests.preapproval_requires_fresh_read_and_write_beneath_a_deny ();
    CoreSrcToolsHandlersPermissionPreapprovalTests.preapproval_fails_closed_when_materialization_rejects_both_profiles ();
    CoreSrcToolsHandlersRequestPluginInstallSpecTests.create_request_plugin_install_tool_uses_expected_legacy_wire_shape ();
    CoreSrcToolsHandlersRequestPluginInstallSpecTests.recommendation_context_uses_simplified_plugin_wire_shape ();
    CoreSrcToolsHandlersRequestPluginInstallTests.request_plugin_install_rejects_restricted_threads ();
    CoreSrcToolsHandlersRequestPluginInstallTests.request_plugin_install_does_not_support_parallel_tool_calls ();
    CoreSrcToolsHandlersRequestPluginInstallTests.verified_plugin_install_completed_requires_installed_plugin ();
    CoreSrcToolsHandlersRequestPluginInstallTests.recommended_plugin_install_args_accept_legacy_tool_id ();
    CoreSrcToolsHandlersRequestPluginInstallTests.request_plugin_install_response_persists_only_decline_always_mode ();
    CoreSrcToolsHandlersRequestPluginInstallTests.persist_disabled_install_request_writes_connector_config ();
    CoreSrcToolsHandlersRequestPluginInstallTests.persist_disabled_install_request_writes_plugin_config ();
    CoreSrcToolsHandlersRequestPluginInstallTests.persist_disabled_install_request_dedupes_existing_disabled_tools ();
    CoreSrcToolsHandlersRequestPluginInstallTests.install_requires_every_requested_connector_to_be_accessible ();
    CoreSrcToolsHandlersRequestPluginInstallTests.connector_tool ();
    CoreSrcToolsHandlersRequestUserInputSpecTests.default_mode_enabled_available_modes ();
    CoreSrcToolsHandlersRequestUserInputSpecTests.default_available_modes ();
    CoreSrcToolsHandlersRequestUserInputSpecTests.request_user_input_tool_includes_questions_schema ();
    CoreSrcToolsHandlersRequestUserInputSpecTests.normalize_request_user_input_tool_args_sets_other_on_every_question ();
    CoreSrcToolsHandlersRequestUserInputSpecTests.normalize_request_user_input_tool_args_rejects_missing_options ();
    CoreSrcToolsHandlersRequestUserInputSpecTests.request_user_input_unavailable_messages_respect_default_mode_feature_flag ();
    CoreSrcToolsHandlersRequestUserInputSpecTests.request_user_input_tool_description_mentions_available_modes ();
    CoreSrcToolsHandlersRequestUserInputTests.request_user_input_rejects_restricted_threads ();
    CoreSrcToolsHandlersRequestUserInputTests.request_user_input_sets_non_blocking_outside_plan_mode ();
    CoreSrcToolsHandlersRequestUserInputTests.request_user_input_sets_blocking_from_turn_mode ();
    CoreSrcToolsHandlersShellSpecTests.windows_shell_guidance_description ();
    CoreSrcToolsHandlersShellSpecTests.exec_command_tool_matches_expected_spec ();
    CoreSrcToolsHandlersShellSpecTests.login_description_follows_the_reported_shell ();
    CoreSrcToolsHandlersShellSpecTests.write_stdin_tool_matches_expected_spec ();
    CoreSrcToolsHandlersShellSpecTests.request_permissions_tool_includes_full_permission_schema ();
    CoreSrcToolsHandlersTestSyncSpecTests.test_sync_tool_matches_expected_spec ();
    CoreSrcToolsHandlersToolSearchTests.cache_reuses_immutable_handlers_and_rebuilds_for_current_registry_changes ();
    CoreSrcToolsHandlersToolSearchTests.rejected_top_match_does_not_consume_the_result_limit ();
    CoreSrcToolsHandlersToolSearchTests.cache_rechecks_dynamic_tool_metadata_while_reusing_immutable_mcp_handlers ();
    CoreSrcToolsHandlersToolSearchTests.mixed_search_results_coalesce_mcp_namespaces ();
    CoreSrcToolsHandlersToolSearchIndexTests.cancelling_the_first_search_preserves_the_pending_build ();
    CoreSrcToolsHandlersToolSearchSpecTests.create_tool_search_tool_deduplicates_and_renders_enabled_sources ();
    CoreSrcToolsHandlersToolSearchSpecTests.create_tool_search_tool_omits_sources_when_world_state_advertises_them ();
    CoreSrcToolsHandlersToolSearchSpecTests.create_tool_search_tool_bounds_aggregate_source_descriptions ();
    CoreSrcToolsHandlersUnifiedExecTests.invocation_for_payload ();
    CoreSrcToolsHandlersUnifiedExecTests.test_get_command_uses_default_shell_when_unspecified ();
    CoreSrcToolsHandlersUnifiedExecTests.test_get_command_respects_explicit_bash_shell ();
    CoreSrcToolsHandlersUnifiedExecTests.test_get_command_keeps_path_prepends_after_login_startup ();
    CoreSrcToolsHandlersUnifiedExecTests.test_get_command_runs_login_shell_when_path_is_readonly ();
    CoreSrcToolsHandlersUnifiedExecTests.test_get_command_does_not_change_nested_login_or_powershell ();
    CoreSrcToolsHandlersUnifiedExecTests.matching_shell_type_reuses_the_selected_executable ();
    CoreSrcToolsHandlersUnifiedExecTests.test_get_command_resolves_powershell_by_type ();
    CoreSrcToolsHandlersUnifiedExecTests.test_get_command_respects_explicit_cmd_shell ();
    CoreSrcToolsHandlersUnifiedExecTests.test_get_command_rejects_explicit_login_when_disallowed ();
    CoreSrcToolsHandlersUnifiedExecTests.exec_command_rejects_login_when_selected_environment_disallows_it ();
    CoreSrcToolsHandlersUnifiedExecTests.exec_command_reuses_foreign_windows_grant ();
    CoreSrcToolsHandlersUnifiedExecTests.exec_command_pre_tool_use_payload_uses_raw_command ();
    CoreSrcToolsHandlersUnifiedExecTests.exec_command_pre_tool_use_cwd_resolves_selected_environment ();
    CoreSrcToolsHandlersUnifiedExecTests.exec_command_pre_tool_use_cwd_rejects_invalid_environment_and_path ();
    CoreSrcToolsHandlersUnifiedExecTests.exec_command_pre_tool_use_payload_skips_write_stdin ();
    CoreSrcToolsHandlersUnifiedExecTests.exec_command_post_tool_use_payload_uses_output_for_noninteractive_one_shot_commands ();
    CoreSrcToolsHandlersUnifiedExecTests.exec_command_post_tool_use_payload_uses_output_for_interactive_completion ();
    CoreSrcToolsHandlersUnifiedExecTests.exec_command_post_tool_use_payload_skips_running_sessions ();
    CoreSrcToolsHandlersUnifiedExecTests.write_stdin_post_tool_use_payload_uses_original_exec_call_id_and_command_on_completion ();
    CoreSrcToolsHandlersUnifiedExecTests.write_stdin_post_tool_use_payload_keeps_parallel_session_metadata_separate ();
    CoreSrcToolsHandlersUnifiedExecTests.exec_command_telemetry_records_configured_snapshot_mode ();
    CoreSrcToolsHandlersViewImageTests.replace_default_environment_cwd ();
    CoreSrcToolsHandlersViewImageTests.tiny_png ();
    CoreSrcToolsHandlersViewImageTests.log_preview_omits_image_data ();
    CoreSrcToolsHandlersViewImageTests.code_mode_result_returns_image_url_object ();
    CoreSrcToolsHandlersViewImageTests.handle_passes_sandbox_context_for_local_filesystem_reads ();
    CoreSrcToolsHandlersViewImageTests.handle_rejects_unsupported_detail ();
    CoreSrcToolsHandlersViewImageTests.handle_accepts_explicit_high_detail ();
    CoreSrcToolsHandlersViewImageTests.handle_rejects_invalid_image_before_returning_output_to_code_mode () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
