(* Completeness deepening round 14 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for
   tools (120 occurrences).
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
let bodied_occurrences = 120
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)

module ToolsBenchesToolCatalog = struct
  let load_schema () : scenario =
    { name = "load_schema";
      source = "tools/benches/tool_catalog.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "expect"; "read"; "from_slice";
        "take" ];
      steps = [ (Expect, "resolve connector fixture");
        (Expect, "read connector fixture");
        (Expect, "decode connector fixture") ] }
  let prepare_connector_schema () : scenario =
    { name = "prepare_connector_schema";
      source = "tools/benches/tool_catalog.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "load_schema"; "bench_local"; "parse_tool_input_schema";
        "black_box"; "expect" ];
      steps = [ (Expect, "prepare fixture schema") ] }
  let encode_responses_lite_catalog () : scenario =
    { name = "encode_responses_lite_catalog";
      source = "tools/benches/tool_catalog.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "load_schema"; "expect";
        "new"; "to_string"; "clone";
        "push"; "bench_local"; "create_tools_json_for_responses_lite";
        "black_box"; "as_slice"; "to_vec" ];
      steps = [ (Expect, "prepare tool schema");
        (Expect, "serialize Responses Lite catalog");
        (Expect, "encode catalog") ] }
end
module ToolsSrcCatalogToolMessageTests = struct
  let catalog_overrides_preserve_tool_fields_and_encryption_with_independent_fallbacks () : scenario =
    { name = "catalog_overrides_preserve_tool_fields_and_encryption_with_independent_fallbacks";
      source = "tools/src/catalog_tool_message_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "from_value"; "unwrap";
        "into"; "with_catalog_tool_message"; "clone";
        "as_str"; "map"; "to_owned" ];
      steps = [ (Assert_eq, "with_catalog_tool_message(bundled.clone(), /*messages*/ None), bundled,");
        (Assert_eq, "with_catalog_tool_message(bundled.clone(), Some(&messages)), expected,") ] }
end
module ToolsSrcCodeModeTests = struct
  let code_mode_input_schema_uses_the_larger_budget () : scenario =
    { name = "code_mode_input_schema_uses_the_larger_budget";
      source = "tools/src/code_mode_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "effective_input_schema_max_bytes" ];
      steps = [ (Assert_eq, "super::effective_input_schema_max_bytes(mcp, code_mode), expected") ] }
  let code_mode_materializes_mcp_output_schemas () : scenario =
    { name = "code_mode_materializes_mcp_output_schemas";
      source = "tools/src/code_mode_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "object"; "clone";
        "mcp_tool_to_responses_api_tool"; "plain"; "unwrap";
        "mcp_call_tool_result_output_schema"; "into"; "collect_code_mode_tool_definitions";
        "default" ];
      steps = [ (Assert_eq, "super::collect_code_mode_tool_definitions( [&ToolSpec::Function(parsed)], Default::default(), codex_code_mode::ToolCatalogFormat::Legacy, ), super::collect_code_mode_tool_definitions( [&ToolSpec::Function(eager)], Default::default(), codex_code_mode::ToolCatalogFormat::Legacy, ),") ] }
  let code_mode_restores_only_omitted_mcp_types_that_survive_compaction () : scenario =
    { name = "code_mode_restores_only_omitted_mcp_types_that_survive_compaction";
      source = "tools/src/code_mode_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "parse_external_tool_input_schema"; "unwrap";
        "parse"; "input_schema"; "clone";
        "parse_dynamic_tool"; "into"; "to_value";
        "parse_tool_input_schema"; "is_empty" ];
      steps = [ (Assert_eq, "options.input_schema(&schema), Some(source.clone())");
        (Assert_eq, "options.input_schema(&dynamic.input_schema), Some(source.clone())");
        (Assert_eq, "serde_json::to_value(&schema).unwrap(), responses");
        (Assert_eq, "super::CodeModeSchemaOptions::default().input_schema(&schema), Some(responses)");
        (Assert, "compacted.code_mode_hints.is_empty()") ] }
  let code_mode_catalog_formats_render_the_same_composed_arguments () : scenario =
    { name = "code_mode_catalog_formats_render_the_same_composed_arguments";
      source = "tools/src/code_mode_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_external_tool_input_schema"; "unwrap"; "into";
        "default"; "collect_code_mode_tool_definitions"; "as_deref";
        "as_str" ];
      steps = [ (Assert_eq, "structured[0].signature.as_deref(), Some(signature.as_str())");
        (Assert_eq, "legacy[0].description, format!( \"Sign up.\\n\\nexec tool declaration:\\n```ts\\ndeclare const tools: {{ {signature} }};\\n```\" ),") ] }
  let code_mode_tool_names_do_not_prefix_the_default_namespace () : scenario =
    { name = "code_mode_tool_names_do_not_prefix_the_default_namespace";
      source = "tools/src/code_mode_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "plain"; "namespaced"; "code_mode_name_for_tool_name" ];
      steps = [ (Assert_eq, "code_mode_name_for_tool_name(&tool_name), \"apply_patch\"");
        (Assert_eq, "code_mode_name_for_tool_name(&ToolName::namespaced(\"editor\", \"apply_patch\")), \"editor__apply_patch\"") ] }
  let augment_tool_spec_for_code_mode_augments_function_tools () : scenario =
    { name = "augment_tool_spec_for_code_mode_augments_function_tools";
      source = "tools/src/code_mode_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "augment_tool_spec_for_code_mode"; "to_string"; "object";
        "from"; "string"; "into" ];
      steps = [ (Assert_eq, "augment_tool_spec_for_code_mode(ToolSpec::Function(ResponsesApiTool { name: \"lookup_order\".to_string(), description: \"Look up an order\".to_string(), strict: false, defer_loading: Some(true), parameters: JsonSchema::object( BTreeMap::from([( \"order_id\".to_string(), JsonSchema::string(/*description*/ None), )]), Some(vec![\"order_id\".to_string()]), Some(AdditionalProperties::Boolean(false)) ), output_schema: Some( json!({ \"type\": \"object\", \"properties\": { \"ok\": {\"type\": \"boolean\"} }, \"required\": [\"ok\"], }) .into() ), })), ToolSpec::Function(ResponsesApiTool { name: \"lookup_order\".to_string(), description: r#\"Look up an order\n\nexec tool declaration:\n```ts\ndeclare const tools: { lookup_order(args: { order_id: string; }): Promise<{ ok: boolean; }>; };\n```\"# .to_string(), strict: false, defer_loading: Some(true), parameters: JsonSchema::object( BTreeMap::from([( \"order_id\".to_string(), JsonSchema::string(/*description*/ None), )]), Some(vec![\"order_id\".to_string()]), Some(AdditionalProperties::Boolean(false)) ), output_schema: Some( json!({ \"type\": \"object\", \"properties\": { \"ok\": {\"type\": \"boolean\"} }, \"required\": [\"ok\"], }) .into() ), })") ] }
  let augment_tool_spec_for_code_mode_preserves_exec_tool_description () : scenario =
    { name = "augment_tool_spec_for_code_mode_preserves_exec_tool_description";
      source = "tools/src/code_mode_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "augment_tool_spec_for_code_mode"; "to_string" ];
      steps = [ (Assert_eq, "augment_tool_spec_for_code_mode(ToolSpec::Freeform(FreeformTool { name: codex_code_mode::PUBLIC_TOOL_NAME.to_string(), description: \"Run code\".to_string(), defer_loading: None, format: FreeformToolFormat { r#type: \"grammar\".to_string(), syntax: \"lark\".to_string(), definition: \"start: \\\"exec\\\"\".to_string(), }, })), ToolSpec::Freeform(FreeformTool { name: codex_code_mode::PUBLIC_TOOL_NAME.to_string(), description: \"Run code\".to_string(), defer_loading: None, format: FreeformToolFormat { r#type: \"grammar\".to_string(), syntax: \"lark\".to_string(), definition: \"start: \\\"exec\\\"\".to_string(), }, })") ] }
  let tool_spec_to_code_mode_tool_definition_returns_augmented_nested_tools () : scenario =
    { name = "tool_spec_to_code_mode_tool_definition_returns_augmented_nested_tools";
      source = "tools/src/code_mode_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "tool_spec_to_code_mode_tool_definition"; "plain" ];
      steps = [ (Assert_eq, "tool_spec_to_code_mode_tool_definition(&spec), Some(codex_code_mode::ToolDefinition { name: \"apply_patch\".to_string(), tool_name: ToolName::plain(\"apply_patch\"), description: r#\"Apply a patch\n\nexec tool declaration:\n```ts\ndeclare const tools: { apply_patch(input: string): Promise<unknown>; };\n```\"# .to_string(), kind: codex_code_mode::CodeModeToolKind::Freeform, input_schema: None, signature: None, input_schema_max_bytes: None, output_schema: None, })") ] }
  let tool_spec_to_code_mode_tool_definition_supports_namespaced_custom_tools () : scenario =
    { name = "tool_spec_to_code_mode_tool_definition_supports_namespaced_custom_tools";
      source = "tools/src/code_mode_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "tool_spec_to_code_mode_tool_definition"; "namespaced" ];
      steps = [ (Assert_eq, "tool_spec_to_code_mode_tool_definition(&spec), Some(codex_code_mode::ToolDefinition { name: \"editor__apply_patch\".to_string(), tool_name: ToolName::namespaced(\"editor\", \"apply_patch\"), description: r#\"Apply a patch\n\nexec tool declaration:\n```ts\ndeclare const tools: { editor__apply_patch(input: string): Promise<unknown>; };\n```\"# .to_string(), kind: codex_code_mode::CodeModeToolKind::Freeform, input_schema: None, signature: None, input_schema_max_bytes: None, output_schema: None, })") ] }
  let tool_search_spec_converts_to_a_callable_code_mode_definition () : scenario =
    { name = "tool_search_spec_converts_to_a_callable_code_mode_definition";
      source = "tools/src/code_mode_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tool_spec_to_code_mode_tool_definition"; "to_string"; "object";
        "from"; "string"; "expect";
        "plain"; "contains" ];
      steps = [ (Expect, "tool search should be callable from Code Mode");
        (Assert_eq, "( &definition.name, &definition.tool_name, &definition.input_schema, definition.input_schema_max_bytes, ), ( &\"tool_search\".to_string(), &ToolName::plain(\"tool_search\"), &Some(json!({ \"type\": \"object\", \"properties\": { \"query\": { \"type\": \"string\" }, }, \"required\": [\"query\"], \"additionalProperties\": false, })), Some(codex_code_mode::DEFAULT_INPUT_SCHEMA_MAX_BYTES), ),");
        (Assert, "definition .description .contains(\"tool_search(args: { query: string; })\")");
        (Assert, "definition .description .contains(\"tools[result.name](arguments)\")");
        (Assert, "!definition.description.contains(\"Native tool discovery\")") ] }
end
module ToolsSrcDynamicToolTests = struct
  let parse_dynamic_tool_sanitizes_input_schema () : scenario =
    { name = "parse_dynamic_tool_sanitizes_input_schema";
      source = "tools/src/dynamic_tool_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "parse_dynamic_tool"; "expect";
        "new"; "default"; "object";
        "from" ];
      steps = [ (Assert_eq, "parse_dynamic_tool(&tool).expect(\"parse dynamic tool\"), ToolDefinition { name: \"lookup_ticket\".to_string(), description: \"Fetch a ticket\".to_string(), input_schema: JsonSchema { code_mode_hints: Box::new([CodeModeSchemaHint { inferred_type: true, ..Default::default() }]), ..JsonSchema::object( BTreeMap::from([(\"id\".to_string(), JsonSchema::default())]), /*required*/ None, /*additional_properties*/ None, ) }, output_schema: None, defer_loading: false, }");
        (Expect, "parse dynamic tool") ] }
  let parse_dynamic_tool_preserves_defer_loading () : scenario =
    { name = "parse_dynamic_tool_preserves_defer_loading";
      source = "tools/src/dynamic_tool_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "parse_dynamic_tool"; "expect";
        "object"; "new" ];
      steps = [ (Assert_eq, "parse_dynamic_tool(&tool).expect(\"parse dynamic tool\"), ToolDefinition { name: \"lookup_ticket\".to_string(), description: \"Fetch a ticket\".to_string(), input_schema: JsonSchema::object( BTreeMap::new(), /*required*/ None, /*additional_properties*/ None ), output_schema: None, defer_loading: true, }");
        (Expect, "parse dynamic tool") ] }
end
module ToolsSrcImageDetailTests = struct
  let explicit_original_is_allowed_when_model_supports_it () : scenario =
    { name = "explicit_original_is_allowed_when_model_supports_it";
      source = "tools/src/image_detail_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "model_info"; "can_request_original_image_detail"; "normalize_output_image_detail" ];
      steps = [ (Assert, "can_request_original_image_detail(&model_info)");
        (Assert_eq, "normalize_output_image_detail(&model_info, Some(ImageDetail::Original)), Some(ImageDetail::Original)");
        (Assert_eq, "normalize_output_image_detail(&model_info, /*detail*/ None), None") ] }
  let explicit_original_is_dropped_without_model_support () : scenario =
    { name = "explicit_original_is_dropped_without_model_support";
      source = "tools/src/image_detail_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "model_info"; "normalize_output_image_detail" ];
      steps = [ (Assert_eq, "normalize_output_image_detail(&model_info, Some(ImageDetail::Original)), None") ] }
  let explicit_non_original_detail_is_preserved () : scenario =
    { name = "explicit_non_original_detail_is_preserved";
      source = "tools/src/image_detail_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "model_info"; "normalize_output_image_detail" ];
      steps = [ (Assert_eq, "normalize_output_image_detail(&model_info, Some(ImageDetail::Auto)), Some(ImageDetail::Auto)");
        (Assert_eq, "normalize_output_image_detail(&model_info, Some(ImageDetail::Low)), Some(ImageDetail::Low)");
        (Assert_eq, "normalize_output_image_detail(&model_info, Some(ImageDetail::High)), Some(ImageDetail::High)") ] }
  let sanitize_original_falls_back_to_high_without_support () : scenario =
    { name = "sanitize_original_falls_back_to_high_without_support";
      source = "tools/src/image_detail_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "from"; "sanitize_original_image_detail" ];
      steps = [ (Assert_eq, "items, vec![ FunctionCallOutputContentItem::InputText { text: \"header\".to_string(), }, FunctionCallOutputContentItem::InputImage { image: ImageReference::Inline { image_url: Arc::from(\"data:image/png;base64,AAA\") }, detail: Some(DEFAULT_IMAGE_DETAIL), }, FunctionCallOutputContentItem::InputImage { image: ImageReference::Inline { image_url: Arc::from(\"data:image/png;base64,BBB\") }, detail: Some(ImageDetail::Low), }, ]") ] }
end
module ToolsSrcIndirectNamespacePrefixesTests = struct
  let plain_tools_join_an_existing_functions_group_only_with_a_prefix () : scenario =
    { name = "plain_tools_join_an_existing_functions_group_only_with_a_prefix";
      source = "tools/src/indirect_namespace_prefixes_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "plain"; "namespaced"; "map";
        "clone"; "to_string"; "from";
        "build_exec_tool_description_and_definitions"; "render"; "from_value";
        "unwrap"; "new"; "as_ref";
        "apply_exec_prompt"; "into"; "default";
        "matches"; "count"; "contains";
        "find"; "iter" ];
      steps = [ (Assert_eq, "render(&tools, &namespaces), original");
        (Assert_eq, "rendered.matches(\"## functions\").count(), 1");
        (Assert, "rendered.contains(\"## functions\\nCatalog guidance.\\n\\nOriginal namespace guidance.\")");
        (Assert, "rendered.find(\"## functions\").unwrap() < rendered.find(\"### `plain`\").unwrap()");
        (Assert_eq, "namespaces[\"functions\"].description, \"Catalog guidance.\"");
        (Assert_eq, "tool.description, original.description");
        (Assert_eq, "flat, original_tools");
        (Assert_eq, "search, expected");
        (Assert_eq, "namespaces[\"functions\"].description, \"Catalog guidance.\"");
        (Assert_eq, "IndirectNamespacePrefixes::new(Some(&shared), server_namespaces, inventory) .err() .expect(\"conflicting contributors\") .to_string(), \"Conflicting indirect description prefixes for namespace `functions`: `mcp_servers.calendar` and `builtin_tool_namespaces.functions`\",");
        (Expect, "conflicting contributors");
        (Assert_eq, "IndirectNamespacePrefixes::new(Some(&overlapping), [], inventory) .err() .expect(\"explicit empty prefix conflicts\") .to_string(), \"Conflicting indirect description prefixes for namespace `functions`: `namespaces.functions` and `builtin_tool_namespaces.functions`\"");
        (Expect, "explicit empty prefix conflicts") ] }
  let flat_tool_descriptions_use_trimmed_namespace_prefixes () : scenario =
    { name = "flat_tool_descriptions_use_trimmed_namespace_prefixes";
      source = "tools/src/indirect_namespace_prefixes_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "into"; "default";
        "to_string"; "plain"; "clone";
        "new"; "unwrap"; "apply_code_mode" ];
      steps = [ (Assert_eq, "tools, [ToolDefinition { description: \"Function guidance.\\n\\nInspect.\".to_string(), ..original }]") ] }
  let matching_prefixes_cover_each_namespace_once () : scenario =
    { name = "matching_prefixes_cover_each_namespace_once";
      source = "tools/src/indirect_namespace_prefixes_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "into"; "default";
        "map"; "namespaced"; "to_string";
        "clone"; "iter"; "as_deref";
        "unwrap"; "chain"; "new";
        "apply_code_mode"; "into_iter"; "as_slice" ];
      steps = [ (Assert_eq, "tools.as_slice(), expected") ] }
  let conflicting_namespace_and_server_prefixes_report_keys_without_values () : scenario =
    { name = "conflicting_namespace_and_server_prefixes_report_keys_without_values";
      source = "tools/src/indirect_namespace_prefixes_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "into"; "default";
        "new"; "err"; "expect";
        "to_string" ];
      steps = [ (Expect, "conflicting prefixes");
        (Assert_eq, "error, \"Conflicting indirect description prefixes for namespace `mcp__reports_one`: `namespaces.mcp__reports_one` and `mcp_servers.reports.one`\",") ] }
  let conflicting_mcp_servers_report_the_shared_namespace () : scenario =
    { name = "conflicting_mcp_servers_report_the_shared_namespace";
      source = "tools/src/indirect_namespace_prefixes_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "into"; "default";
        "new"; "err"; "expect";
        "to_string" ];
      steps = [ (Expect, "conflicting prefixes");
        (Assert_eq, "error, \"Conflicting indirect description prefixes for namespace `shared`: `mcp_servers.reports.one` and `mcp_servers.reports.two`\",") ] }
end
module ToolsSrcJsonSchemaCompactionTests = struct
  let collapse_deep_schema_objects_traverses_schema_children () : scenario =
    { name = "collapse_deep_schema_objects_traverses_schema_children";
      source = "tools/src/json_schema/compaction_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "collapse_deep_schema_objects" ];
      steps = [ (Assert_eq, "schema, serde_json::json!({ \"type\": \"object\", \"properties\": { \"object_parent\": { \"type\": \"object\", \"properties\": { \"complex\": { \"type\": \"object\", \"properties\": { \"nested\": {} } }, \"scalar\": { \"type\": \"string\" } } }, \"array_parent\": { \"type\": \"array\", \"items\": { \"type\": \"object\", \"properties\": { \"nested\": {} } } }, \"map_parent\": { \"type\": \"object\", \"additionalProperties\": { \"type\": \"object\", \"properties\": { \"nested\": {} } } }, \"union_parent\": { \"anyOf\": [ { \"type\": \"object\", \"properties\": { \"nested\": {} } }, { \"type\": \"string\" } ] } } })") ] }
end
module ToolsSrcJsonSchemaTypesTests = struct
  let json_schema_serializes_encrypted_marker () : scenario =
    { name = "json_schema_serializes_encrypted_marker";
      source = "tools/src/json_schema/types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "string"; "to_string"; "with_encrypted";
        "to_value"; "expect" ];
      steps = [ (Assert_eq, "serde_json::to_value(schema).expect(\"serialize schema\"), serde_json::json!({ \"type\": \"string\", \"description\": \"Secret value\", \"encrypted\": true, })");
        (Expect, "serialize schema") ] }
end
module ToolsSrcJsonSchemaTests = struct
  let catalog_parameters_preserve_schema_without_normalization () : scenario =
    { name = "catalog_parameters_preserve_schema_without_normalization";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_catalog_tool_parameters"; "to_string"; "expect";
        "to_value"; "unwrap" ];
      steps = [ (Expect, "catalog schema");
        (Assert_eq, "serde_json::to_value(parsed).unwrap(), parameters") ] }
  let catalog_parameters_reject_invalid_shapes () : scenario =
    { name = "catalog_parameters_reject_invalid_shapes";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_catalog_tool_parameters" ];
      steps = [ (Assert_eq, "parse_catalog_tool_parameters(parameters), Err(reason)") ] }
  let parse_tool_input_schema_coerces_boolean_schemas () : scenario =
    { name = "parse_tool_input_schema_coerces_boolean_schemas";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "string" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::string(/*description*/ None)") ] }
  let parse_tool_input_schema_infers_object_shape_and_defaults_properties () : scenario =
    { name = "parse_tool_input_schema_infers_object_shape_and_defaults_properties";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "from"; "to_string"; "default" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object( BTreeMap::from([(\"query\".to_string(), JsonSchema::default())]), /*required*/ None, /*additional_properties*/ None )") ] }
  let parse_tool_input_schema_coerces_unrecognized_object_schema_to_empty_schema () : scenario =
    { name = "parse_tool_input_schema_coerces_unrecognized_object_schema_to_empty_schema";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "default" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::default()") ] }
  let parse_tool_input_schema_preserves_integer_and_defaults_array_items () : scenario =
    { name = "parse_tool_input_schema_preserves_integer_and_defaults_array_items";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "from"; "to_string"; "integer";
        "array"; "string" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object( BTreeMap::from([ ( \"page\".to_string(), JsonSchema::integer(/*description*/ None), ), ( \"tags\".to_string(), JsonSchema::array( JsonSchema::string(/*description*/ None), /*description*/ None, ) ), ]), /*required*/ None, /*additional_properties*/ None )") ] }
  let parse_tool_input_schema_sanitizes_additional_properties_schema () : scenario =
    { name = "parse_tool_input_schema_sanitizes_additional_properties_schema";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "new"; "from"; "to_string";
        "any_of"; "string"; "number" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object( BTreeMap::new(), /*required*/ None, Some(AdditionalProperties::Schema(Box::new(JsonSchema::object( BTreeMap::from([( \"value\".to_string(), JsonSchema::any_of( vec![ JsonSchema::string(/*description*/ None), JsonSchema::number(/*description*/ None), ], /*description*/ None, ), )]), Some(vec![\"value\".to_string()]), /*additional_properties*/ None, )))) )") ] }
  let parse_tool_input_schema_infers_object_shape_from_boolean_additional_properties_only () : scenario =
    { name = "parse_tool_input_schema_infers_object_shape_from_boolean_additional_properties_only";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "new"; "into" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object(BTreeMap::new(), /*required*/ None, Some(false.into()))") ] }
  let parse_tool_input_schema_infers_number_from_numeric_keywords () : scenario =
    { name = "parse_tool_input_schema_infers_number_from_numeric_keywords";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "number" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::number(/*description*/ None)") ] }
  let parse_tool_input_schema_infers_number_from_multiple_of () : scenario =
    { name = "parse_tool_input_schema_infers_number_from_multiple_of";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "number" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::number(/*description*/ None)") ] }
  let parse_tool_input_schema_infers_string_from_enum_const_and_format_keywords () : scenario =
    { name = "parse_tool_input_schema_infers_string_from_enum_const_and_format_keywords";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "string_enum";
        "string" ];
      steps = [ (Expect, "parse enum schema");
        (Expect, "parse const schema");
        (Expect, "parse format schema");
        (Assert_eq, "enum_schema, JsonSchema::string_enum( vec![serde_json::json!(\"fast\"), serde_json::json!(\"safe\")], /*description*/ None, )");
        (Assert_eq, "const_schema, JsonSchema::string_enum(vec![serde_json::json!(\"file\")], /*description*/ None)");
        (Assert_eq, "format_schema, JsonSchema::string(/*description*/ None)") ] }
  let parse_tool_input_schema_preserves_empty_schema () : scenario =
    { name = "parse_tool_input_schema_preserves_empty_schema";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "default" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::default()") ] }
  let parse_tool_input_schema_preserves_nested_empty_schema () : scenario =
    { name = "parse_tool_input_schema_preserves_nested_empty_schema";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "from"; "to_string"; "default" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object( BTreeMap::from([( \"metadata\".to_string(), JsonSchema::object( BTreeMap::from([(\"extra\".to_string(), JsonSchema::default())]), /*required*/ None, /*additional_properties*/ None, ) )]), /*required*/ None, /*additional_properties*/ None, )") ] }
  let parse_tool_input_schema_infers_array_from_prefix_items () : scenario =
    { name = "parse_tool_input_schema_infers_array_from_prefix_items";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "array";
        "string" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::array( JsonSchema::string(/*description*/ None), /*description*/ None, )") ] }
  let parse_tool_input_schema_preserves_boolean_additional_properties_on_inferred_object () : scenario =
    { name = "parse_tool_input_schema_preserves_boolean_additional_properties_on_inferred_object";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "from"; "to_string"; "new";
        "into" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object( BTreeMap::from([( \"metadata\".to_string(), JsonSchema::object(BTreeMap::new(), /*required*/ None, Some(true.into())), )]), /*required*/ None, /*additional_properties*/ None )") ] }
  let parse_tool_input_schema_infers_object_shape_from_schema_additional_properties_only () : scenario =
    { name = "parse_tool_input_schema_infers_object_shape_from_schema_additional_properties_only";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "new"; "string"; "into" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object( BTreeMap::new(), /*required*/ None, Some(JsonSchema::string(/*description*/ None).into()) )") ] }
  let parse_tool_input_schema_rewrites_const_to_single_value_enum () : scenario =
    { name = "parse_tool_input_schema_rewrites_const_to_single_value_enum";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "string_enum" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::string_enum(vec![serde_json::json!(\"tagged\")], /*description*/ None)") ] }
  let parse_tool_input_schema_rejects_singleton_null_type () : scenario =
    { name = "parse_tool_input_schema_rejects_singleton_null_type";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect_err"; "to_string";
        "contains" ];
      steps = [ (Assert, "err.to_string() .contains(\"tool input schema must not be a singleton null type\"), \"unexpected error: {err}\"") ] }
  let parse_tool_input_schema_fills_default_properties_for_nullable_object_union () : scenario =
    { name = "parse_tool_input_schema_fills_default_properties_for_nullable_object_union";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "new";
        "default" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema { schema_type: Some(JsonSchemaType::Multiple(Box::new([ JsonSchemaPrimitiveType::Object, JsonSchemaPrimitiveType::Null, ]))), properties: Some(Box::default()), ..Default::default() }") ] }
  let parse_tool_input_schema_fills_default_items_for_nullable_array_union () : scenario =
    { name = "parse_tool_input_schema_fills_default_items_for_nullable_array_union";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "new";
        "string"; "default" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema { schema_type: Some(JsonSchemaType::Multiple(Box::new([ JsonSchemaPrimitiveType::Array, JsonSchemaPrimitiveType::Null, ]))), items: Some(Box::new(JsonSchema::string(/*description*/ None))), ..Default::default() }") ] }
  let parse_tool_input_schema_preserves_nested_nullable_any_of_shape () : scenario =
    { name = "parse_tool_input_schema_preserves_nested_nullable_any_of_shape";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "from"; "to_string"; "any_of";
        "array"; "integer"; "null";
        "string"; "into" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object( BTreeMap::from([( \"open\".to_string(), JsonSchema::any_of( vec![ JsonSchema::array( JsonSchema::object( BTreeMap::from([ ( \"lineno\".to_string(), JsonSchema::any_of( vec![ JsonSchema::integer(/*description*/ None), JsonSchema::null(/*description*/ None), ], /*description*/ None, ), ), ( \"ref_id\".to_string(), JsonSchema::string(/*description*/ None), ), ]), Some(vec![\"ref_id\".to_string()]), Some(false.into()), ), /*description*/ None, ), JsonSchema::null(/*description*/ None), ], /*description*/ None, ), ),]), /*required*/ None, /*additional_properties*/ None )") ] }
  let parse_tool_input_schema_preserves_nested_nullable_type_union () : scenario =
    { name = "parse_tool_input_schema_preserves_nested_nullable_type_union";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "from"; "to_string"; "new";
        "into"; "default" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object( BTreeMap::from([( \"nickname\".to_string(), JsonSchema { schema_type: Some(JsonSchemaType::Multiple(Box::new([ JsonSchemaPrimitiveType::String, JsonSchemaPrimitiveType::Null, ]))), description: Some(\"Optional nickname\".into()), ..Default::default() }, )]), Some(vec![\"nickname\".to_string()]), Some(false.into()), )") ] }
  let parse_tool_input_schema_preserves_nested_any_of_property () : scenario =
    { name = "parse_tool_input_schema_preserves_nested_any_of_property";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "from"; "to_string"; "any_of";
        "string"; "number" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object( BTreeMap::from([( \"query\".to_string(), JsonSchema::any_of( vec![ JsonSchema::string(/*description*/ None), JsonSchema::number(/*description*/ None), ], /*description*/ None, ), )]), /*required*/ None, /*additional_properties*/ None )") ] }
  let parse_tool_input_schema_preserves_nested_one_of_property () : scenario =
    { name = "parse_tool_input_schema_preserves_nested_one_of_property";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "from"; "to_string"; "one_of";
        "string_enum"; "number" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object( BTreeMap::from([( \"query\".to_string(), JsonSchema::one_of( vec![ JsonSchema::string_enum( vec![serde_json::json!(\"exact\")], /*description*/ None, ), JsonSchema::number(/*description*/ None), ], /*description*/ None, ), )]), /*required*/ None, /*additional_properties*/ None )") ] }
  let parse_tool_input_schema_preserves_nested_all_of_property () : scenario =
    { name = "parse_tool_input_schema_preserves_nested_all_of_property";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "from"; "to_string"; "all_of";
        "string"; "default" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object( BTreeMap::from([( \"query\".to_string(), JsonSchema::all_of( vec![ JsonSchema::string(/*description*/ None), JsonSchema::default(), ], /*description*/ None, ), )]), /*required*/ None, /*additional_properties*/ None )") ] }
  let parse_tool_input_schema_preserves_type_unions_without_rewriting_to_any_of () : scenario =
    { name = "parse_tool_input_schema_preserves_type_unions_without_rewriting_to_any_of";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "new";
        "into"; "default" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema { schema_type: Some(JsonSchemaType::Multiple(Box::new([ JsonSchemaPrimitiveType::String, JsonSchemaPrimitiveType::Null, ]))), description: Some(\"optional string\".into()), ..Default::default() }") ] }
  let parse_tool_input_schema_preserves_explicit_enum_type_union () : scenario =
    { name = "parse_tool_input_schema_preserves_explicit_enum_type_union";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "new";
        "into"; "default" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema { schema_type: Some(JsonSchemaType::Multiple(Box::new([ JsonSchemaPrimitiveType::String, JsonSchemaPrimitiveType::Null, ]))), description: Some(\"optional response length\".into()), enum_values: Some(Box::new([ serde_json::json!(\"short\"), serde_json::json!(\"medium\"), serde_json::json!(\"long\"), ])), ..Default::default() }") ] }
  let many_string_properties () : scenario =
    { name = "many_string_properties";
      source = "tools/src/json_schema_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "map"; "collect" ];
      steps = [ ] }
  let parse_large_tool_input_schema_compacts_descriptions_only_on_default_path () : scenario =
    { name = "parse_large_tool_input_schema_compacts_descriptions_only_on_default_path";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "parse_tool_input_schema"; "expect";
        "to_value"; "parse_tool_input_schema_without_compaction"; "parse_external_tool_input_schema";
        "is_err" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "serde_json::to_value(schema).expect(\"serialize schema\"), serde_json::json!({ \"type\": \"object\", \"properties\": { \"metadata\": { \"$ref\": \"#/$defs/metadata\", \"encrypted\": true } }, \"$defs\": { \"metadata\": { \"type\": \"string\" } } })");
        (Expect, "serialize schema");
        (Expect, "parse schema");
        (Assert_eq, "serde_json::to_value(schema).expect(\"serialize schema\"), serde_json::json!({ \"type\": \"object\", \"description\": \"x\".repeat(5_500), \"properties\": { \"metadata\": { \"$ref\": \"#/$defs/metadata\", \"encrypted\": true } }, \"$defs\": { \"metadata\": { \"type\": \"string\", \"description\": \"Metadata value\" } } })");
        (Expect, "serialize schema");
        (Assert, "super::parse_external_tool_input_schema(&input_schema, Some(100)).is_err()") ] }
  let parse_large_tool_input_schema_ignores_dropped_metadata_for_budget () : scenario =
    { name = "parse_large_tool_input_schema_ignores_dropped_metadata_for_budget";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "has_encrypted_arguments"; "as_object";
        "unwrap"; "parse_tool_input_schema"; "expect";
        "to_value" ];
      steps = [ (Assert, "!super::has_encrypted_arguments(input.as_object().unwrap())");
        (Expect, "parse schema");
        (Assert_eq, "serde_json::to_value(schema).expect(\"serialize schema\"), serde_json::json!({ \"type\": \"object\", \"properties\": { \"event\": { \"type\": \"object\", \"properties\": { \"recurrence\": { \"type\": \"object\", \"properties\": { \"pattern\": { \"type\": \"string\" } } } } } } })");
        (Expect, "serialize schema") ] }
  let parse_large_tool_input_schema_stops_after_dropping_root_definitions_when_under_budget () : scenario =
    { name = "parse_large_tool_input_schema_stops_after_dropping_root_definitions_when_under_budget";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "repeat"; "many_string_properties";
        "expect"; "to_value" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "serde_json::to_value(schema).expect(\"serialize schema\"), serde_json::json!({ \"type\": \"object\", \"properties\": { \"event\": { \"type\": \"object\", \"properties\": { \"recurrence\": { \"type\": \"object\", \"properties\": { \"pattern\": { \"type\": \"string\" } } } } }, \"metadata\": {} } })");
        (Expect, "serialize schema") ] }
  let parse_large_tool_input_schema_strips_descriptions_without_removing_description_property () : scenario =
    { name = "parse_large_tool_input_schema_strips_descriptions_without_removing_description_property";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "repeat"; "expect";
        "to_value" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "serde_json::to_value(schema).expect(\"serialize schema\"), serde_json::json!({ \"type\": \"object\", \"properties\": { \"choice\": { \"anyOf\": [ { \"type\": \"string\" }, { \"type\": \"number\" } ] }, \"description\": { \"type\": \"string\" }, \"extras\": { \"type\": \"object\", \"properties\": {}, \"additionalProperties\": { \"type\": \"string\" } }, \"metadata\": { \"type\": \"object\", \"properties\": { \"label\": { \"type\": \"string\" } } }, \"tags\": { \"type\": \"array\", \"items\": { \"type\": \"string\" } } } })");
        (Expect, "serialize schema") ] }
  let parse_large_tool_input_schema_prunes_compositions_as_last_resort () : scenario =
    { name = "parse_large_tool_input_schema_prunes_compositions_as_last_resort";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "new"; "insert";
        "to_string"; "parse_tool_input_schema"; "expect";
        "to_value" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "serde_json::to_value(schema).expect(\"serialize schema\"), serde_json::json!({ \"type\": \"object\", \"properties\": { \"choice\": {} } })");
        (Expect, "serialize schema") ] }
  let parse_large_tool_input_schema_prunes_single_composition_variant_if_still_over_budget () : scenario =
    { name = "parse_large_tool_input_schema_prunes_single_composition_variant_if_still_over_budget";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "repeat"; "expect";
        "to_value" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "serde_json::to_value(schema).expect(\"serialize schema\"), serde_json::json!({ \"type\": \"object\", \"properties\": { \"choice\": {} } })");
        (Expect, "serialize schema") ] }
  let parse_large_tool_input_schema_preserves_object_enum_literal_descriptions () : scenario =
    { name = "parse_large_tool_input_schema_preserves_object_enum_literal_descriptions";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "repeat"; "expect";
        "to_value" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "serde_json::to_value(schema).expect(\"serialize schema\"), serde_json::json!({ \"type\": \"object\", \"properties\": { \"choice\": { \"type\": \"string\", \"enum\": [ { \"description\": \"first literal\", \"id\": 1 }, { \"description\": \"second literal\", \"id\": 2 } ] } } })");
        (Expect, "serialize schema") ] }
  let parse_tool_input_schema_preserves_string_enum_constraints () : scenario =
    { name = "parse_tool_input_schema_preserves_string_enum_constraints";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "object";
        "from"; "to_string"; "string_enum" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema::object( BTreeMap::from([ ( \"kind\".to_string(), JsonSchema::string_enum( vec![serde_json::json!(\"tagged\")], /*description*/ None, ), ), ( \"response_length\".to_string(), JsonSchema::string_enum( vec![ serde_json::json!(\"short\"), serde_json::json!(\"medium\"), serde_json::json!(\"long\"), ], /*description*/ None, ), ), ( \"scope\".to_string(), JsonSchema::string_enum( vec![serde_json::json!(\"one\"), serde_json::json!(\"two\")], /*description*/ None, ), ), ]), /*required*/ None, /*additional_properties*/ None )") ] }
  let parse_tool_input_schema_preserves_refs_and_prunes_unreachable_defs () : scenario =
    { name = "parse_tool_input_schema_preserves_refs_and_prunes_unreachable_defs";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "new";
        "from"; "to_string"; "into";
        "default"; "object"; "string" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema { schema_type: Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object)), properties: Some(Box::new(BTreeMap::from([( \"user\".to_string(), JsonSchema { schema_ref: Some(\"#/$defs/User\".into()), ..Default::default() }, )]))), defs: Some(Box::new(BTreeMap::from([( \"User\".to_string(), JsonSchema::object( BTreeMap::from([( \"name\".to_string(), JsonSchema::string(/*description*/ None), )]), /*required*/ None, /*additional_properties*/ None, ), )]))), ..Default::default() }") ] }
  let parse_tool_input_schema_preserves_refs_from_properties_named_def_tables () : scenario =
    { name = "parse_tool_input_schema_preserves_refs_from_properties_named_def_tables";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "new";
        "from"; "to_string"; "into";
        "default"; "string" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema { schema_type: Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object)), properties: Some(Box::new(BTreeMap::from([( \"$defs\".to_string(), JsonSchema { schema_ref: Some(\"#/$defs/User\".into()), ..Default::default() }, )]))), defs: Some(Box::new(BTreeMap::from([( \"User\".to_string(), JsonSchema::string(/*description*/ None), )]))), ..Default::default() }") ] }
  let parse_tool_input_schema_collects_refs_from_schema_child_keywords () : scenario =
    { name = "parse_tool_input_schema_collects_refs_from_schema_child_keywords";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "to_value" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "serde_json::to_value(schema).expect(\"serialize schema\"), serde_json::json!({ \"type\": \"object\", \"properties\": { \"choice\": { \"anyOf\": [ {\"$ref\": \"#/$defs/Choice\"}, {\"type\": \"string\"} ] }, \"combined\": { \"allOf\": [ {\"$ref\": \"#/$defs/Combined\"}, {\"type\": \"object\", \"properties\": {}} ] }, \"exclusive_choice\": { \"oneOf\": [ {\"$ref\": \"#/$defs/ExclusiveChoice\"}, {\"type\": \"integer\"} ] }, \"items_holder\": { \"type\": \"array\", \"items\": {\"$ref\": \"#/$defs/Item\"} }, \"map_holder\": { \"type\": \"object\", \"properties\": {}, \"additionalProperties\": {\"$ref\": \"#/$defs/Extra\"} } }, \"$defs\": { \"Combined\": {\"type\": \"object\", \"properties\": {}}, \"Choice\": {\"type\": \"boolean\"}, \"ExclusiveChoice\": {\"type\": \"null\"}, \"Extra\": {\"type\": \"number\"}, \"Item\": {\"type\": \"string\"} } })");
        (Expect, "serialize schema") ] }
  let parse_tool_input_schema_handles_cyclic_local_refs () : scenario =
    { name = "parse_tool_input_schema_handles_cyclic_local_refs";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "new";
        "from"; "to_string"; "into";
        "default"; "object" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema { schema_type: Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object)), properties: Some(Box::new(BTreeMap::from([( \"node\".to_string(), JsonSchema { schema_ref: Some(\"#/$defs/Node\".into()), ..Default::default() }, )]))), defs: Some(Box::new(BTreeMap::from([( \"Node\".to_string(), JsonSchema::object( BTreeMap::from([( \"next\".to_string(), JsonSchema { schema_ref: Some(\"#/$defs/Node\".into()), ..Default::default() }, )]), /*required*/ None, /*additional_properties*/ None, ), )]))), ..Default::default() }") ] }
  let parse_tool_input_schema_preserves_legacy_definitions () : scenario =
    { name = "parse_tool_input_schema_preserves_legacy_definitions";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "new";
        "from"; "to_string"; "into";
        "default"; "object"; "string" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema { schema_type: Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object)), properties: Some(Box::new(BTreeMap::from([( \"user\".to_string(), JsonSchema { schema_ref: Some(\"#/definitions/User\".into()), ..Default::default() }, )]))), definitions: Some(Box::new(BTreeMap::from([ ( \"Profile\".to_string(), JsonSchema::object( BTreeMap::from([( \"name\".to_string(), JsonSchema::string(/*description*/ None), )]), /*required*/ None, /*additional_properties*/ None, ), ), ( \"User\".to_string(), JsonSchema::object( BTreeMap::from([( \"profile\".to_string(), JsonSchema { schema_ref: Some(\"#/definitions/Profile\".into()), ..Default::default() }, )]), /*required*/ None, /*additional_properties*/ None, ), ), ]))), ..Default::default() }") ] }
  let parse_tool_input_schema_preserves_unresolved_and_external_refs () : scenario =
    { name = "parse_tool_input_schema_preserves_unresolved_and_external_refs";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "new";
        "from"; "to_string"; "into";
        "default" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema { schema_type: Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object)), properties: Some(Box::new(BTreeMap::from([ ( \"missing\".to_string(), JsonSchema { schema_ref: Some(\"#/$defs/Missing\".into()), ..Default::default() }, ), ( \"remote\".to_string(), JsonSchema { schema_ref: Some(\"https://example.com/schema.json\".into()), ..Default::default() }, ), ]))), ..Default::default() }") ] }
  let parse_tool_input_schema_preserves_nested_defs_ref_parent () : scenario =
    { name = "parse_tool_input_schema_preserves_nested_defs_ref_parent";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "new";
        "from"; "to_string"; "into";
        "default"; "object"; "string" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema { schema_type: Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object)), properties: Some(Box::new(BTreeMap::from([( \"name\".to_string(), JsonSchema { schema_ref: Some(\"#/$defs/User/properties/name\".into()), ..Default::default() }, )]))), defs: Some(Box::new(BTreeMap::from([( \"User\".to_string(), JsonSchema::object( BTreeMap::from([( \"name\".to_string(), JsonSchema::string(/*description*/ None), )]), /*required*/ None, /*additional_properties*/ None, ), )]))), ..Default::default() }") ] }
  let parse_tool_input_schema_preserves_percent_encoded_definition_refs () : scenario =
    { name = "parse_tool_input_schema_preserves_percent_encoded_definition_refs";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "new";
        "from"; "to_string"; "into";
        "default"; "string" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema { schema_type: Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object)), properties: Some(Box::new(BTreeMap::from([ ( \"profile\".to_string(), JsonSchema { schema_ref: Some(\"#/%24defs/Profile%7E0Name\".into()), ..Default::default() }, ), ( \"user\".to_string(), JsonSchema { schema_ref: Some(\"#/$defs/User%20Name\".into()), ..Default::default() }, ), ]))), defs: Some(Box::new(BTreeMap::from([ ( \"Profile~Name\".to_string(), JsonSchema::string(/*description*/ None), ), ( \"User Name\".to_string(), JsonSchema::string(/*description*/ None), ), ]))), ..Default::default() }") ] }
  let parse_tool_input_schema_drops_malformed_definition_tables () : scenario =
    { name = "parse_tool_input_schema_drops_malformed_definition_tables";
      source = "tools/src/json_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_tool_input_schema"; "expect"; "new";
        "from"; "to_string"; "into";
        "default" ];
      steps = [ (Expect, "parse schema");
        (Assert_eq, "schema, JsonSchema { schema_type: Some(JsonSchemaType::Single(JsonSchemaPrimitiveType::Object)), properties: Some(Box::new(BTreeMap::from([( \"user\".to_string(), JsonSchema { schema_ref: Some(\"#/$defs/User\".into()), ..Default::default() }, )]))), ..Default::default() }") ] }
end
module ToolsSrcMcpToolTests = struct
  let mcp_schema_max_bytes_uses_the_utf8_compaction_threshold () : scenario =
    { name = "mcp_schema_max_bytes_uses_the_utf8_compaction_threshold";
      source = "tools/src/mcp_tool_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "mcp_tool"; "clone";
        "to_vec"; "expect"; "len";
        "parse_mcp_tool_with_schema_max_bytes"; "to_value" ];
      steps = [ (Expect, "schema JSON");
        (Expect, "argument types fit without descriptions");
        (Expect, "parameter description fits");
        (Assert_eq, "serde_json::to_value(compacted.input_schema).expect(\"schema\"), expected_compacted");
        (Expect, "schema");
        (Assert_eq, "serde_json::to_value(expanded.input_schema).expect(\"schema\"), input_schema");
        (Expect, "schema") ] }
  let parse_mcp_tool_inserts_empty_properties () : scenario =
    { name = "parse_mcp_tool_inserts_empty_properties";
      source = "tools/src/mcp_tool_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "mcp_tool"; "parse_mcp_tool"; "expect";
        "to_string"; "object"; "new";
        "mcp_call_tool_result_output_schema"; "into" ];
      steps = [ (Assert_eq, "parse_mcp_tool(&tool).expect(\"parse MCP tool\"), ToolDefinition { name: \"no_props\".to_string(), description: \"No properties\".to_string(), input_schema: JsonSchema::object( BTreeMap::new(), /*required*/ None, /*additional_properties*/ None ), output_schema: Some(mcp_call_tool_result_output_schema(serde_json::json!({})).into()), defer_loading: false, }");
        (Expect, "parse MCP tool") ] }
  let agent_plugin_mcp_tool_bounds_model_visible_description () : scenario =
    { name = "agent_plugin_mcp_tool_bounds_model_visible_description";
      source = "tools/src/mcp_tool_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "mcp_tool"; "parse_agent_plugin_mcp_tool";
        "expect"; "len" ];
      steps = [ (Expect, "parse Agent Plugin MCP tool");
        (Assert_eq, "parsed.description.len(), super::MAX_MCP_TOOL_DESCRIPTION_BYTES - 1") ] }
  let legacy_mcp_tool_preserves_long_description () : scenario =
    { name = "legacy_mcp_tool_preserves_long_description";
      source = "tools/src/mcp_tool_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "mcp_tool"; "parse_mcp_tool";
        "expect" ];
      steps = [ (Assert_eq, "parse_mcp_tool(&tool) .expect(\"parse legacy MCP tool\") .description, description");
        (Expect, "parse legacy MCP tool") ] }
  let parse_mcp_tool_preserves_top_level_output_schema () : scenario =
    { name = "parse_mcp_tool_preserves_top_level_output_schema";
      source = "tools/src/mcp_tool_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "mcp_tool"; "new"; "object";
        "parse_mcp_tool"; "expect"; "to_string";
        "mcp_call_tool_result_output_schema"; "into" ];
      steps = [ (Assert_eq, "parse_mcp_tool(&tool).expect(\"parse MCP tool\"), ToolDefinition { name: \"with_output\".to_string(), description: \"Has output schema\".to_string(), input_schema: JsonSchema::object( BTreeMap::new(), /*required*/ None, /*additional_properties*/ None ), output_schema: Some( mcp_call_tool_result_output_schema(serde_json::json!({ \"properties\": { \"result\": { \"properties\": { \"nested\": {} } } }, \"required\": [\"result\"] })) .into() ), defer_loading: false, }");
        (Expect, "parse MCP tool") ] }
  let parse_mcp_tool_preserves_output_schema_without_inferred_type () : scenario =
    { name = "parse_mcp_tool_preserves_output_schema_without_inferred_type";
      source = "tools/src/mcp_tool_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "mcp_tool"; "new"; "object";
        "parse_mcp_tool"; "expect"; "to_string";
        "mcp_call_tool_result_output_schema"; "into" ];
      steps = [ (Assert_eq, "parse_mcp_tool(&tool).expect(\"parse MCP tool\"), ToolDefinition { name: \"with_enum_output\".to_string(), description: \"Has enum output schema\".to_string(), input_schema: JsonSchema::object( BTreeMap::new(), /*required*/ None, /*additional_properties*/ None ), output_schema: Some( mcp_call_tool_result_output_schema(serde_json::json!({ \"enum\": [\"ok\", \"error\"] })) .into() ), defer_loading: false, }");
        (Expect, "parse MCP tool") ] }
end
module ToolsSrcOutputSchemaTests = struct
  let materializing_mcp_output_preserves_json_and_keeps_mutations_private () : scenario =
    { name = "materializing_mcp_output_preserves_json_and_keeps_mutations_private";
      source = "tools/src/output_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_str"; "unwrap"; "new";
        "from_mcp_output_schema"; "clone"; "to_value";
        "to_string"; "as_ref" ];
      steps = [ (Assert_eq, "serde_json::to_string(&materialized[\"properties\"][\"structuredContent\"]).unwrap(), serde_json::to_string(&raw).unwrap(),");
        (Assert_eq, "schema.to_value()[\"properties\"][\"structuredContent\"], Value::Object(raw.as_ref().clone()),") ] }
  let materialized_and_lazy_schemas_compare_in_both_directions () : scenario =
    { name = "materialized_and_lazy_schemas_compare_in_both_directions";
      source = "tools/src/output_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_value"; "unwrap"; "default";
        "new"; "from_mcp_output_schema"; "from";
        "to_value"; "clone"; "into_value" ];
      steps = [ (Assert_eq, "materialized, lazy");
        (Assert_eq, "lazy, materialized");
        (Assert_ne, "different, lazy");
        (Assert_ne, "lazy, different");
        (Assert_eq, "lazy.clone().into_value(), materialized.clone().into_value()");
        (Assert_eq, "lazy.into_value(), materialized.into_value()") ] }
  let consuming_unique_json_schema_reuses_storage () : scenario =
    { name = "consuming_unique_json_schema_reuses_storage";
      source = "tools/src/output_schema_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "as_str"; "unwrap"; "as_ptr";
        "from"; "into_value" ];
      steps = [ (Assert_eq, "value, serde_json::json!({\"description\": \"An output schema\"})");
        (Assert_eq, "value[\"description\"].as_str().unwrap().as_ptr(), description_ptr") ] }
end
module ToolsSrcRequestPluginInstallTests = struct
  let build_request_plugin_install_elicitation_request_uses_expected_shape () : scenario =
    { name = "build_request_plugin_install_elicitation_request_uses_expected_shape";
      source = "tools/src/request_plugin_install_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "to_string"; "build_request_plugin_install_elicitation_request" ];
      steps = [ (Assert_eq, "request, ElicitationRequest::Form { meta: Some(json!(RequestPluginInstallMeta { codex_approval_kind: REQUEST_PLUGIN_INSTALL_APPROVAL_KIND_VALUE, persist: REQUEST_PLUGIN_INSTALL_PERSIST_ALWAYS_VALUE, tool_type: DiscoverableToolType::Connector, suggest_type: DiscoverableToolAction::Install, suggest_reason: \"Plan and reference events from your calendar\", tool_id: \"connector_2128aebfecb84f64a069897515042a44\", tool_name: \"Google Calendar\", suggestion_id: None, install_url: Some( \"https://chatgpt.com/apps/google-calendar/connector_2128aebfecb84f64a069897515042a44\" ), remote_plugin_id: None, app_connector_ids: None, })), message: \"Plan and reference events from your calendar\".to_string(), requested_schema: json!({ \"type\": \"object\", \"properties\": {}, }), },") ] }
  let build_request_plugin_install_elicitation_request_injects_plugin_metadata () : scenario =
    { name = "build_request_plugin_install_elicitation_request_injects_plugin_metadata";
      source = "tools/src/request_plugin_install_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "to_string"; "build_request_plugin_install_elicitation_request" ];
      steps = [ (Assert_eq, "request, ElicitationRequest::Form { meta: Some(json!(RequestPluginInstallMeta { codex_approval_kind: REQUEST_PLUGIN_INSTALL_APPROVAL_KIND_VALUE, persist: REQUEST_PLUGIN_INSTALL_PERSIST_ALWAYS_VALUE, tool_type: DiscoverableToolType::Plugin, suggest_type: DiscoverableToolAction::Install, suggest_reason: \"Use the sample plugin's skills and MCP server\", tool_id: \"sample@openai-curated-remote\", tool_name: \"Sample Plugin\", suggestion_id: Some(\"request_plugin_install_install-sample\"), install_url: None, remote_plugin_id: Some(\"plugins~Plugin_sample\"), app_connector_ids: Some(&[\"connector_calendar\".to_string()]), })), message: \"Use the sample plugin's skills and MCP server\".to_string(), requested_schema: json!({ \"type\": \"object\", \"properties\": {}, }), },") ] }
  let build_request_plugin_install_meta_uses_expected_shape () : scenario =
    { name = "build_request_plugin_install_meta_uses_expected_shape";
      source = "tools/src/request_plugin_install_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "to_string"; "build_request_plugin_install_meta" ];
      steps = [ (Assert_eq, "meta, RequestPluginInstallMeta { codex_approval_kind: REQUEST_PLUGIN_INSTALL_APPROVAL_KIND_VALUE, persist: REQUEST_PLUGIN_INSTALL_PERSIST_ALWAYS_VALUE, tool_type: DiscoverableToolType::Connector, suggest_type: DiscoverableToolAction::Install, suggest_reason: \"Find and reference emails from your inbox\", tool_id: \"connector_68df038e0ba48191908c8434991bbac2\", tool_name: \"Gmail\", suggestion_id: None, install_url: Some( \"https://chatgpt.com/apps/gmail/connector_68df038e0ba48191908c8434991bbac2\" ), remote_plugin_id: None, app_connector_ids: None, },") ] }
end
module ToolsSrcResponseHistory = struct
  let retains_tail_through_latest_user_message () : scenario =
    { name = "retains_tail_through_latest_user_message";
      source = "tools/src/response_history.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "message"; "retain_tail_from_last_n_user_messages" ];
      steps = [ (Assert_eq, "items, vec![ message(\"user\", \"previous user\"), message(\"assistant\", \"previous assistant\"), message(\"user\", \"current user\"), ]") ] }
  let truncates_assistant_output_text_across_items () : scenario =
    { name = "truncates_assistant_output_text_across_items";
      source = "tools/src/response_history.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "message"; "truncate_assistant_output_text_to_token_budget";
        "truncate_text" ];
      steps = [ (Assert_eq, "items, vec![ message(\"user\", \"previous user\"), message( \"assistant\", &truncate_text(&long_assistant, TruncationPolicy::Tokens(2)), ), message(\"user\", \"current user\"), ]") ] }
end
module ToolsSrcResponsesApiTests = struct
  let freeform_tool_deferral_matches_function_tool_wire_shape () : scenario =
    { name = "freeform_tool_deferral_matches_function_tool_wire_shape";
      source = "tools/src/responses_api_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_value"; "clone"; "expect";
        "to_value" ];
      steps = [ (Expect, "deserialize legacy freeform tool");
        (Assert_eq, "tool.defer_loading, None");
        (Assert_eq, "serde_json::to_value(&tool).expect(\"serialize eager freeform tool\"), expected_wire_shape");
        (Expect, "serialize eager freeform tool");
        (Assert_eq, "serde_json::to_value(tool).expect(\"serialize deferred freeform tool\"), expected_wire_shape");
        (Expect, "serialize deferred freeform tool") ] }
  let tool_definition_to_responses_api_tool_omits_false_defer_loading () : scenario =
    { name = "tool_definition_to_responses_api_tool_omits_false_defer_loading";
      source = "tools/src/responses_api_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tool_definition_to_responses_api_tool"; "to_string"; "object";
        "from"; "string"; "into" ];
      steps = [ (Assert_eq, "tool_definition_to_responses_api_tool(ToolDefinition { name: \"lookup_order\".to_string(), description: \"Look up an order\".to_string(), input_schema: JsonSchema::object( BTreeMap::from([( \"order_id\".to_string(), JsonSchema::string(/*description*/ None), )]), Some(vec![\"order_id\".to_string()]), Some(false.into()) ), output_schema: Some(json!({\"type\": \"object\"}).into()), defer_loading: false, }), ResponsesApiTool { name: \"lookup_order\".to_string(), description: \"Look up an order\".to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object( BTreeMap::from([( \"order_id\".to_string(), JsonSchema::string(/*description*/ None), )]), Some(vec![\"order_id\".to_string()]), Some(false.into()) ), output_schema: Some(json!({\"type\": \"object\"}).into()), }") ] }
  let dynamic_tool_to_responses_api_tool_preserves_defer_loading () : scenario =
    { name = "dynamic_tool_to_responses_api_tool_preserves_defer_loading";
      source = "tools/src/responses_api_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "dynamic_tool_to_responses_api_tool"; "expect";
        "object"; "from"; "string";
        "into" ];
      steps = [ (Assert_eq, "dynamic_tool_to_responses_api_tool(&tool).expect(\"convert dynamic tool\"), ResponsesApiTool { name: \"lookup_order\".to_string(), description: \"Look up an order\".to_string(), strict: false, defer_loading: Some(true), parameters: JsonSchema::object( BTreeMap::from([( \"order_id\".to_string(), JsonSchema::string(/*description*/ None), )]), Some(vec![\"order_id\".to_string()]), Some(false.into()) ), output_schema: None, }");
        (Expect, "convert dynamic tool") ] }
  let mcp_tool_to_deferred_responses_api_tool_sets_defer_loading () : scenario =
    { name = "mcp_tool_to_deferred_responses_api_tool_sets_defer_loading";
      source = "tools/src/responses_api_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "object"; "mcp_tool_to_deferred_responses_api_tool";
        "namespaced"; "expect"; "to_string";
        "from"; "string"; "into" ];
      steps = [ (Assert_eq, "mcp_tool_to_deferred_responses_api_tool( &ToolName::namespaced(\"mcp__codex_apps__\", \"lookup_order\"), &tool, ) .expect(\"convert deferred tool\"), ResponsesApiTool { name: \"lookup_order\".to_string(), description: \"Look up an order\".to_string(), strict: false, defer_loading: Some(true), parameters: JsonSchema::object( BTreeMap::from([( \"order_id\".to_string(), JsonSchema::string(/*description*/ None), )]), Some(vec![\"order_id\".to_string()]), Some(false.into()) ), output_schema: None, }");
        (Expect, "convert deferred tool") ] }
  let agent_plugin_mcp_tool_uses_fallback_for_oversized_schema () : scenario =
    { name = "agent_plugin_mcp_tool_uses_fallback_for_oversized_schema";
      source = "tools/src/responses_api_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "map"; "collect"; "new";
        "object"; "agent_plugin_mcp_tool_to_responses_api_tool"; "from";
        "expect"; "into"; "plain";
        "repeat"; "is_err" ];
      steps = [ (Assert_eq, "agent_plugin_mcp_tool_to_responses_api_tool(&ToolName::from(\"oversized\"), &tool) .expect(\"Agent Plugin MCP tool should use a fallback schema\") .parameters, JsonSchema::object(BTreeMap::new(), /*required*/ None, Some(true.into()))");
        (Expect, "Agent Plugin MCP tool should use a fallback schema");
        (Assert, "agent_plugin_mcp_tool_to_responses_api_tool(&oversized_name, &tool).is_err()") ] }
  let legacy_mcp_tool_accepts_oversized_schema () : scenario =
    { name = "legacy_mcp_tool_accepts_oversized_schema";
      source = "tools/src/responses_api_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "map"; "collect"; "new";
        "object"; "to_vec"; "as_ref";
        "expect"; "len"; "mcp_tool_to_responses_api_tool";
        "from"; "tool_spec_to_code_mode_tool_definition"; "contains" ];
      steps = [ (Expect, "MCP input schema JSON");
        (Assert, "schema_bytes > codex_code_mode::DEFAULT_INPUT_SCHEMA_MAX_BYTES");
        (Expect, "legacy MCP conversion must preserve existing acceptance");
        (Expect, "Code Mode tool");
        (Assert_eq, "definition.input_schema_max_bytes, Some(expected_limit)");
        (Assert, "definition.description.contains(expected_type)") ] }
  let loadable_tool_spec_namespace_serializes_with_deferred_child_tools () : scenario =
    { name = "loadable_tool_spec_namespace_serializes_with_deferred_child_tools";
      source = "tools/src/responses_api_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "object"; "default";
        "to_value"; "expect" ];
      steps = [ (Expect, "serialize namespace");
        (Assert_eq, "value, json!({ \"type\": \"namespace\", \"name\": \"mcp__codex_apps__calendar\", \"description\": \"Plan events\", \"tools\": [ { \"type\": \"function\", \"name\": \"create_event\", \"description\": \"Create a calendar event.\", \"strict\": false, \"defer_loading\": true, \"parameters\": { \"type\": \"object\", \"properties\": {} } } ] })") ] }
end
module ToolsSrcToolConfigTests = struct
  let request_user_input_modes_follow_default_mode_feature () : scenario =
    { name = "request_user_input_modes_follow_default_mode_feature";
      source = "tools/src/tool_config_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "with_defaults"; "disable"; "request_user_input_available_modes";
        "enable" ];
      steps = [ (Assert_eq, "request_user_input_available_modes(&features), vec![ModeKind::Plan]");
        (Assert_eq, "request_user_input_available_modes(&features), vec![ModeKind::Default, ModeKind::Plan]") ] }
end
module ToolsSrcToolDefinitionTests = struct
  let renamed_overrides_name_only () : scenario =
    { name = "renamed_overrides_name_only";
      source = "tools/src/tool_definition_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tool_definition"; "renamed"; "to_string" ];
      steps = [ (Assert_eq, "tool_definition().renamed(\"mcp__orders__lookup_order\".to_string()), ToolDefinition { name: \"mcp__orders__lookup_order\".to_string(), ..tool_definition() }") ] }
  let into_deferred_drops_output_schema_and_sets_defer_loading () : scenario =
    { name = "into_deferred_drops_output_schema_and_sets_defer_loading";
      source = "tools/src/tool_definition_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "tool_definition"; "into_deferred" ];
      steps = [ (Assert_eq, "tool_definition().into_deferred(), ToolDefinition { output_schema: None, defer_loading: true, ..tool_definition() }") ] }
end
module ToolsSrcToolDiscoveryTests = struct
  let discoverable_tool_enums_use_expected_wire_names () : scenario =
    { name = "discoverable_tool_enums_use_expected_wire_names";
      source = "tools/src/tool_discovery_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ ];
      steps = [ (Assert_eq, "json!({ \"tool_type\": DiscoverableToolType::Connector, \"action_type\": DiscoverableToolAction::Install, }), json!({ \"tool_type\": \"connector\", \"action_type\": \"install\", })") ] }
  let filter_request_plugin_install_discoverable_tools_for_codex_tui_omits_plugins () : scenario =
    { name = "filter_request_plugin_install_discoverable_tools_for_codex_tui_omits_plugins";
      source = "tools/src/tool_discovery_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "to_string"; "clone";
        "new"; "filter_request_plugin_install_discoverable_tools_for_client" ];
      steps = [ (Assert_eq, "filter_request_plugin_install_discoverable_tools_for_client( discoverable_tools, Some(\"codex-tui\"), ), vec![connector]") ] }
end
module ToolsSrcToolOutputTests = struct
  let code_mode_text_preserves_message_content () : scenario =
    { name = "code_mode_text_preserves_message_content";
      source = "tools/src/tool_output_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "from"; "response_input_to_code_mode_result" ];
      steps = [ (Assert_eq, "response_input_to_code_mode_result(response), serde_json::json!( \"Input text\\nOutput text\\nfile_123\\ndata:image/png;base64,abc\\ndata:audio/wav;base64,def\\nfile_audio\" )") ] }
end
module ToolsSrcToolSearchTests = struct
  let shared_search_specs_preserve_results_and_release_the_source () : scenario =
    { name = "shared_search_specs_preserve_results_and_release_the_source";
      source = "tools/src/tool_search_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "object"; "new";
        "into"; "clone"; "namespaced";
        "from_spec"; "unwrap"; "tool_names";
        "to_loadable_spec"; "downgrade"; "from_shared_spec";
        "drop"; "upgrade"; "is_some";
        "is_none" ];
      steps = [ (Assert_eq, "normalized.entry.tool_names().collect::<Vec<_>>(), expected_names");
        (Assert, "weak.upgrade().is_some(), \"search retains the original spec rather than a deep copy\"");
        (Assert_eq, "info.entry.to_loadable_spec(), expected");
        (Assert_eq, "info.entry.tool_names().collect::<Vec<_>>(), expected_names");
        (Assert, "weak.upgrade().is_none(), \"search does not keep discarded catalogs alive\"") ] }
  let top_level_function_search_results_use_the_default_namespace () : scenario =
    { name = "top_level_function_search_results_use_the_default_namespace";
      source = "tools/src/tool_search_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "object"; "new";
        "into"; "clone"; "from_tool_spec";
        "expect"; "to_loadable_spec" ];
      steps = [ (Expect, "top-level function should be searchable");
        (Assert_eq, "( search_info.entry.search_text.clone(), search_info.entry.to_loadable_spec() ), ( \"lookup_order lookup order Look up an order\".to_string(), LoadableToolSpec::Namespace(ResponsesApiNamespace { name: \"functions\".to_string(), description: String::new(), tools: vec![ResponsesApiNamespaceTool::Function(ResponsesApiTool { defer_loading: Some(true), output_schema: None, ..function_tool })], }), )") ] }
  let top_level_custom_tools_are_searchable () : scenario =
    { name = "top_level_custom_tools_are_searchable";
      source = "tools/src/tool_search_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "from_tool_spec"; "clone";
        "expect"; "to_loadable_spec"; "new" ];
      steps = [ (Expect, "top-level custom tool should be searchable");
        (Assert_eq, "( search_info.entry.search_text.clone(), search_info.entry.to_loadable_spec() ), ( \"apply_patch Apply a patch lark\".to_string(), LoadableToolSpec::Namespace(ResponsesApiNamespace { name: \"functions\".to_string(), description: String::new(), tools: vec![ResponsesApiNamespaceTool::Custom(crate::FreeformTool { defer_loading: Some(true), ..custom_tool })], }), )") ] }
  let default_search_text_uses_model_visible_namespace_metadata_once () : scenario =
    { name = "default_search_text_uses_model_visible_namespace_metadata_once";
      source = "tools/src/tool_search_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "object"; "from"; "to_string";
        "string"; "into"; "from_tool_spec";
        "expect" ];
      steps = [ (Expect, "namespace should be searchable");
        (Assert_eq, "search_info.entry.search_text, \"codex_app Manage Codex automations. automation_update automation update Create or update automations. Automation options. mode Update mode. schedule Schedule settings. timezone IANA timezone.\"") ] }
  let mixed_namespaced_function_and_custom_tools_are_searchable () : scenario =
    { name = "mixed_namespaced_function_and_custom_tools_are_searchable";
      source = "tools/src/tool_search_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "object"; "new";
        "into"; "clone"; "from_tool_spec";
        "expect"; "to_loadable_spec" ];
      steps = [ (Expect, "mixed namespace should be searchable");
        (Assert_eq, "search_info.entry.search_text, \"editor Editing tools lookup_order lookup order Look up an order apply_patch Apply a patch lark\"");
        (Assert_eq, "search_info.entry.to_loadable_spec(), LoadableToolSpec::Namespace(crate::ResponsesApiNamespace { name: \"editor\".to_string(), description: \"Editing tools\".to_string(), tools: vec![ ResponsesApiNamespaceTool::Function(ResponsesApiTool { defer_loading: Some(true), output_schema: None, ..function_tool }), ResponsesApiNamespaceTool::Custom(crate::FreeformTool { defer_loading: Some(true), ..custom_tool }), ], })") ] }
end
module ToolsSrcToolSpecTests = struct
  let tool_spec_name_covers_all_variants () : scenario =
    { name = "tool_spec_name_covers_all_variants";
      source = "tools/src/tool_spec_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "object"; "new";
        "name" ];
      steps = [ (Assert_eq, "ToolSpec::Function(ResponsesApiTool { name: \"lookup_order\".to_string(), description: \"Look up an order\".to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object( BTreeMap::new(), /*required*/ None, /*additional_properties*/ None ), output_schema: None, }) .name(), \"lookup_order\"");
        (Assert_eq, "ToolSpec::Namespace(ResponsesApiNamespace { name: \"mcp__demo__\".to_string(), description: \"Demo tools\".to_string(), tools: Vec::new(), }) .name(), \"mcp__demo__\"");
        (Assert_eq, "ToolSpec::ToolSearch { execution: \"sync\".to_string(), description: \"Search for tools\".to_string(), parameters: JsonSchema::object( BTreeMap::new(), /*required*/ None, /*additional_properties*/ None ), } .name(), \"tool_search\"");
        (Assert_eq, "ToolSpec::WebSearch { external_web_access: Some(true), indexed_web_access: None, filters: None, user_location: None, search_context_size: None, search_content_types: None, } .name(), \"web_search\"");
        (Assert_eq, "ToolSpec::Freeform(FreeformTool { name: \"exec\".to_string(), description: \"Run a command\".to_string(), defer_loading: None, format: FreeformToolFormat { r#type: \"grammar\".to_string(), syntax: \"lark\".to_string(), definition: \"start: \\\"exec\\\"\".to_string(), }, }) .name(), \"exec\"") ] }
  let web_search_config_converts_to_responses_api_types () : scenario =
    { name = "web_search_config_converts_to_responses_api_types";
      source = "tools/src/tool_spec_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "to_string" ];
      steps = [ (Assert_eq, "ResponsesApiWebSearchFilters::from(ConfigWebSearchFilters { allowed_domains: Some(vec![\"example.com\".to_string()]), }), ResponsesApiWebSearchFilters { allowed_domains: Some(vec![\"example.com\".to_string()]), }");
        (Assert_eq, "ResponsesApiWebSearchUserLocation::from(ConfigWebSearchUserLocation { r#type: WebSearchUserLocationType::Approximate, country: Some(\"US\".to_string()), region: Some(\"California\".to_string()), city: Some(\"San Francisco\".to_string()), timezone: Some(\"America/Los_Angeles\".to_string()), }), ResponsesApiWebSearchUserLocation { r#type: WebSearchUserLocationType::Approximate, country: Some(\"US\".to_string()), region: Some(\"California\".to_string()), city: Some(\"San Francisco\".to_string()), timezone: Some(\"America/Los_Angeles\".to_string()), }") ] }
  let create_tools_json_for_responses_api_includes_top_level_name () : scenario =
    { name = "create_tools_json_for_responses_api_includes_top_level_name";
      source = "tools/src/tool_spec_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "create_tools_json_for_responses_api"; "to_string"; "object";
        "from"; "string"; "expect" ];
      steps = [ (Assert_eq, "create_tools_json_for_responses_api(&[ToolSpec::Function(ResponsesApiTool { name: \"demo\".to_string(), description: \"A demo tool\".to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object( BTreeMap::from([(\"foo\".to_string(), JsonSchema::string(/*description*/ None),)]), /*required*/ None, /*additional_properties*/ None ), output_schema: None, })]) .expect(\"serialize tools\"), vec![json!({ \"type\": \"function\", \"name\": \"demo\", \"description\": \"A demo tool\", \"strict\": false, \"parameters\": { \"type\": \"object\", \"properties\": { \"foo\": { \"type\": \"string\" } }, }, })]");
        (Expect, "serialize tools") ] }
  let responses_lite_function () : scenario =
    { name = "responses_lite_function";
      source = "tools/src/tool_spec_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "object"; "new" ];
      steps = [ ] }
  let responses_lite_groups_default_function_and_custom_tools () : scenario =
    { name = "responses_lite_groups_default_function_and_custom_tools";
      source = "tools/src/tool_spec_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "object"; "new";
        "responses_lite_function"; "clone"; "create_tools_json_for_responses_lite";
        "expect"; "create_tools_json_for_responses_api"; "unwrap" ];
      steps = [ (Expect, "serialize Responses Lite tools");
        (Expect, "serialize expected tool namespaces");
        (Assert_eq, "serde_json::to_string(&tools).unwrap(), serde_json::to_string(&expected).unwrap(),") ] }
  let responses_lite_preserves_empty_functions_namespace_description () : scenario =
    { name = "responses_lite_preserves_empty_functions_namespace_description";
      source = "tools/src/tool_spec_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "create_tools_json_for_responses_lite"; "responses_lite_function"; "expect" ];
      steps = [ (Expect, "serialize Responses Lite tools");
        (Assert_eq, "tools[0][\"description\"], \"\"") ] }
  let responses_lite_does_not_add_an_empty_functions_namespace () : scenario =
    { name = "responses_lite_does_not_add_an_empty_functions_namespace";
      source = "tools/src/tool_spec_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "create_tools_json_for_responses_lite"; "to_string"; "new";
        "expect"; "is_empty" ];
      steps = [ (Expect, "serialize Responses Lite tools");
        (Assert, "tools.is_empty()") ] }
  let raw_tool_json_matches_value_encoding () : scenario =
    { name = "raw_tool_json_matches_value_encoding";
      source = "tools/src/tool_spec_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "object"; "new";
        "create_tools_json_for_responses_api"; "expect"; "create_tools_raw_json_for_responses_api";
        "get" ];
      steps = [ (Expect, "serialize tools");
        (Expect, "serialize raw tools");
        (Assert_eq, "serde_json::from_str::<Vec<serde_json::Value>>(raw.get()).expect(\"parse raw tools\"), expected,");
        (Expect, "parse raw tools") ] }
  let namespace_tool_spec_serializes_expected_wire_shape () : scenario =
    { name = "namespace_tool_spec_serializes_expected_wire_shape";
      source = "tools/src/tool_spec_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_value"; "to_string"; "object";
        "from"; "string"; "expect" ];
      steps = [ (Assert_eq, "serde_json::to_value(ToolSpec::Namespace(ResponsesApiNamespace { name: \"mcp__demo__\".to_string(), description: \"Demo tools\".to_string(), tools: vec![ ResponsesApiNamespaceTool::Function(ResponsesApiTool { name: \"lookup_order\".to_string(), description: \"Look up an order\".to_string(), strict: false, defer_loading: None, parameters: JsonSchema::object( BTreeMap::from([( \"order_id\".to_string(), JsonSchema::string(/*description*/ None), )]), /*required*/ None, /*additional_properties*/ None, ), output_schema: None, }), ResponsesApiNamespaceTool::Custom(FreeformTool { name: \"apply_patch\".to_string(), description: \"Apply a patch\".to_string(), defer_loading: None, format: FreeformToolFormat { r#type: \"grammar\".to_string(), syntax: \"lark\".to_string(), definition: \"start: \\\"patch\\\"\".to_string(), }, }), ], })) .expect(\"serialize namespace tool\"), json!({ \"type\": \"namespace\", \"name\": \"mcp__demo__\", \"description\": \"Demo tools\", \"tools\": [ { \"type\": \"function\", \"name\": \"lookup_order\", \"description\": \"Look up an order\", \"strict\": false, \"parameters\": { \"type\": \"object\", \"properties\": { \"order_id\": { \"type\": \"string\" }, }, }, }, { \"type\": \"custom\", \"name\": \"apply_patch\", \"description\": \"Apply a patch\", \"format\": { \"type\": \"grammar\", \"syntax\": \"lark\", \"definition\": \"start: \\\"patch\\\"\", }, }, ], })");
        (Expect, "serialize namespace tool") ] }
  let web_search_tool_spec_serializes_expected_wire_shape () : scenario =
    { name = "web_search_tool_spec_serializes_expected_wire_shape";
      source = "tools/src/tool_spec_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_value"; "to_string"; "expect" ];
      steps = [ (Assert_eq, "serde_json::to_value(ToolSpec::WebSearch { external_web_access: Some(true), indexed_web_access: Some(true), filters: Some(ResponsesApiWebSearchFilters { allowed_domains: Some(vec![\"example.com\".to_string()]), }), user_location: Some(ResponsesApiWebSearchUserLocation { r#type: WebSearchUserLocationType::Approximate, country: Some(\"US\".to_string()), region: Some(\"California\".to_string()), city: Some(\"San Francisco\".to_string()), timezone: Some(\"America/Los_Angeles\".to_string()), }), search_context_size: Some(WebSearchContextSize::High), search_content_types: Some(vec![\"text\".to_string(), \"image\".to_string()]), }) .expect(\"serialize web_search\"), json!({ \"type\": \"web_search\", \"external_web_access\": true, \"indexed_web_access\": true, \"filters\": { \"allowed_domains\": [\"example.com\"], }, \"user_location\": { \"type\": \"approximate\", \"country\": \"US\", \"region\": \"California\", \"city\": \"San Francisco\", \"timezone\": \"America/Los_Angeles\", }, \"search_context_size\": \"high\", \"search_content_types\": [\"text\", \"image\"], })");
        (Expect, "serialize web_search") ] }
  let tool_search_tool_spec_serializes_expected_wire_shape () : scenario =
    { name = "tool_search_tool_spec_serializes_expected_wire_shape";
      source = "tools/src/tool_spec_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_value"; "to_string"; "object";
        "from"; "string"; "expect" ];
      steps = [ (Assert_eq, "serde_json::to_value(ToolSpec::ToolSearch { execution: \"sync\".to_string(), description: \"Search app tools\".to_string(), parameters: JsonSchema::object( BTreeMap::from([( \"query\".to_string(), JsonSchema::string(Some(\"Tool search query\".to_string()),), )]), Some(vec![\"query\".to_string()]), Some(AdditionalProperties::Boolean(false)) ), }) .expect(\"serialize tool_search\"), json!({ \"type\": \"tool_search\", \"execution\": \"sync\", \"description\": \"Search app tools\", \"parameters\": { \"type\": \"object\", \"properties\": { \"query\": { \"type\": \"string\", \"description\": \"Tool search query\", } }, \"required\": [\"query\"], \"additionalProperties\": false, }, })");
        (Expect, "serialize tool_search") ] }
end
module ToolsTestsJsonSchemaPolicyFixtures = struct
  let json_schema_policy_fixtures_convert_to_responses_tools () : scenario =
    { name = "json_schema_policy_fixtures_convert_to_responses_tools";
      source = "tools/tests/json_schema_policy_fixtures.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "into_iter"; "map"; "convert_fixture_tool";
        "to_value"; "expect"; "get";
        "cloned"; "unwrap_or"; "is_some_and";
        "pointer"; "is_none"; "is_some" ];
      steps = [ (Expect, "responses parameters should serialize");
        (Assert_eq, "actual, expected, \"{} should {message}\", fixture_tool.name");
        (Assert, "parameters.get(\"properties\").is_some_and(Value::is_object), \"{} should produce a parameters.properties object\", fixture_tool.name");
        (Assert_eq, "parameters.pointer(&expected.pointer), Some(&expected.value), \"{} should preserve {}\", fixture_tool.name, expected.pointer");
        (Assert, "parameters.pointer(pointer).is_none(), \"{} should prune unreachable definition {pointer}\", fixture_tool.name");
        (Assert, "fixture_tool.input_schema.pointer(pointer).is_some(), \"{} fixture should contain expected dropped field {pointer}\", fixture_tool.name");
        (Assert, "parameters.pointer(pointer).is_none(), \"{} should drop field {pointer} after JsonSchema conversion\", fixture_tool.name") ] }
  let json_schema_policy_oversized_golden_schema_triggers_compaction () : scenario =
    { name = "json_schema_policy_oversized_golden_schema_triggers_compaction";
      source = "tools/tests/json_schema_policy_fixtures.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "load_fixture"; "first"; "expect";
        "compact_json_len"; "convert_fixture_tool"; "to_value";
        "pointer"; "is_none" ];
      steps = [ (Expect, "oversized fixture should contain a tool");
        (Expect, "responses parameters serialize");
        (Assert, "output_bytes < input_bytes, \"compaction should reduce schema size from {input_bytes} bytes\"");
        (Assert, "parameters.pointer(pointer).is_none(), \"oversized schema should {message}\"");
        (Assert_eq, "parameters.pointer(pointer), Some(&expected), \"oversized schema should {message}\"") ] }
  let load_fixture () : scenario =
    { name = "load_fixture";
      source = "tools/tests/json_schema_policy_fixtures.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "expect"; "read_to_string"; "from_str" ];
      steps = [ (Expect, "fixture should resolve");
        (Expect, "fixture should be readable");
        (Expect, "fixture should contain valid JSON") ] }
  let convert_fixture_tool () : scenario =
    { name = "convert_fixture_tool";
      source = "tools/tests/json_schema_policy_fixtures.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "as_object"; "expect"; "clone";
        "new"; "to_string"; "mcp_tool_to_responses_api_tool";
        "namespaced" ];
      steps = [ (Expect, "tool input_schema should be an object");
        (Expect, "fixture tool should convert to a responses API tool") ] }
  let compact_json_len () : scenario =
    { name = "compact_json_len";
      source = "tools/tests/json_schema_policy_fixtures.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "to_vec"; "expect"; "len" ];
      steps = [ (Expect, "value should serialize to compact JSON") ] }
end
let all_scenarios : scenario list =
  [ ToolsBenchesToolCatalog.load_schema ();
    ToolsBenchesToolCatalog.prepare_connector_schema ();
    ToolsBenchesToolCatalog.encode_responses_lite_catalog ();
    ToolsSrcCatalogToolMessageTests.catalog_overrides_preserve_tool_fields_and_encryption_with_independent_fallbacks ();
    ToolsSrcCodeModeTests.code_mode_input_schema_uses_the_larger_budget ();
    ToolsSrcCodeModeTests.code_mode_materializes_mcp_output_schemas ();
    ToolsSrcCodeModeTests.code_mode_restores_only_omitted_mcp_types_that_survive_compaction ();
    ToolsSrcCodeModeTests.code_mode_catalog_formats_render_the_same_composed_arguments ();
    ToolsSrcCodeModeTests.code_mode_tool_names_do_not_prefix_the_default_namespace ();
    ToolsSrcCodeModeTests.augment_tool_spec_for_code_mode_augments_function_tools ();
    ToolsSrcCodeModeTests.augment_tool_spec_for_code_mode_preserves_exec_tool_description ();
    ToolsSrcCodeModeTests.tool_spec_to_code_mode_tool_definition_returns_augmented_nested_tools ();
    ToolsSrcCodeModeTests.tool_spec_to_code_mode_tool_definition_supports_namespaced_custom_tools ();
    ToolsSrcCodeModeTests.tool_search_spec_converts_to_a_callable_code_mode_definition ();
    ToolsSrcDynamicToolTests.parse_dynamic_tool_sanitizes_input_schema ();
    ToolsSrcDynamicToolTests.parse_dynamic_tool_preserves_defer_loading ();
    ToolsSrcImageDetailTests.explicit_original_is_allowed_when_model_supports_it ();
    ToolsSrcImageDetailTests.explicit_original_is_dropped_without_model_support ();
    ToolsSrcImageDetailTests.explicit_non_original_detail_is_preserved ();
    ToolsSrcImageDetailTests.sanitize_original_falls_back_to_high_without_support ();
    ToolsSrcIndirectNamespacePrefixesTests.plain_tools_join_an_existing_functions_group_only_with_a_prefix ();
    ToolsSrcIndirectNamespacePrefixesTests.flat_tool_descriptions_use_trimmed_namespace_prefixes ();
    ToolsSrcIndirectNamespacePrefixesTests.matching_prefixes_cover_each_namespace_once ();
    ToolsSrcIndirectNamespacePrefixesTests.conflicting_namespace_and_server_prefixes_report_keys_without_values ();
    ToolsSrcIndirectNamespacePrefixesTests.conflicting_mcp_servers_report_the_shared_namespace ();
    ToolsSrcJsonSchemaCompactionTests.collapse_deep_schema_objects_traverses_schema_children ();
    ToolsSrcJsonSchemaTypesTests.json_schema_serializes_encrypted_marker ();
    ToolsSrcJsonSchemaTests.catalog_parameters_preserve_schema_without_normalization ();
    ToolsSrcJsonSchemaTests.catalog_parameters_reject_invalid_shapes ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_coerces_boolean_schemas ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_infers_object_shape_and_defaults_properties ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_coerces_unrecognized_object_schema_to_empty_schema ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_integer_and_defaults_array_items ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_sanitizes_additional_properties_schema ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_infers_object_shape_from_boolean_additional_properties_only ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_infers_number_from_numeric_keywords ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_infers_number_from_multiple_of ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_infers_string_from_enum_const_and_format_keywords ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_empty_schema ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_nested_empty_schema ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_infers_array_from_prefix_items ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_boolean_additional_properties_on_inferred_object ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_infers_object_shape_from_schema_additional_properties_only ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_rewrites_const_to_single_value_enum ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_rejects_singleton_null_type ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_fills_default_properties_for_nullable_object_union ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_fills_default_items_for_nullable_array_union ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_nested_nullable_any_of_shape ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_nested_nullable_type_union ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_nested_any_of_property ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_nested_one_of_property ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_nested_all_of_property ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_type_unions_without_rewriting_to_any_of ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_explicit_enum_type_union ();
    ToolsSrcJsonSchemaTests.many_string_properties ();
    ToolsSrcJsonSchemaTests.parse_large_tool_input_schema_compacts_descriptions_only_on_default_path ();
    ToolsSrcJsonSchemaTests.parse_large_tool_input_schema_ignores_dropped_metadata_for_budget ();
    ToolsSrcJsonSchemaTests.parse_large_tool_input_schema_stops_after_dropping_root_definitions_when_under_budget ();
    ToolsSrcJsonSchemaTests.parse_large_tool_input_schema_strips_descriptions_without_removing_description_property ();
    ToolsSrcJsonSchemaTests.parse_large_tool_input_schema_prunes_compositions_as_last_resort ();
    ToolsSrcJsonSchemaTests.parse_large_tool_input_schema_prunes_single_composition_variant_if_still_over_budget ();
    ToolsSrcJsonSchemaTests.parse_large_tool_input_schema_preserves_object_enum_literal_descriptions ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_string_enum_constraints ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_refs_and_prunes_unreachable_defs ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_refs_from_properties_named_def_tables ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_collects_refs_from_schema_child_keywords ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_handles_cyclic_local_refs ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_legacy_definitions ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_unresolved_and_external_refs ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_nested_defs_ref_parent ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_preserves_percent_encoded_definition_refs ();
    ToolsSrcJsonSchemaTests.parse_tool_input_schema_drops_malformed_definition_tables ();
    ToolsSrcMcpToolTests.mcp_schema_max_bytes_uses_the_utf8_compaction_threshold ();
    ToolsSrcMcpToolTests.parse_mcp_tool_inserts_empty_properties ();
    ToolsSrcMcpToolTests.agent_plugin_mcp_tool_bounds_model_visible_description ();
    ToolsSrcMcpToolTests.legacy_mcp_tool_preserves_long_description ();
    ToolsSrcMcpToolTests.parse_mcp_tool_preserves_top_level_output_schema ();
    ToolsSrcMcpToolTests.parse_mcp_tool_preserves_output_schema_without_inferred_type ();
    ToolsSrcOutputSchemaTests.materializing_mcp_output_preserves_json_and_keeps_mutations_private ();
    ToolsSrcOutputSchemaTests.materialized_and_lazy_schemas_compare_in_both_directions ();
    ToolsSrcOutputSchemaTests.consuming_unique_json_schema_reuses_storage ();
    ToolsSrcRequestPluginInstallTests.build_request_plugin_install_elicitation_request_uses_expected_shape ();
    ToolsSrcRequestPluginInstallTests.build_request_plugin_install_elicitation_request_injects_plugin_metadata ();
    ToolsSrcRequestPluginInstallTests.build_request_plugin_install_meta_uses_expected_shape ();
    ToolsSrcResponseHistory.retains_tail_through_latest_user_message ();
    ToolsSrcResponseHistory.truncates_assistant_output_text_across_items ();
    ToolsSrcResponsesApiTests.freeform_tool_deferral_matches_function_tool_wire_shape ();
    ToolsSrcResponsesApiTests.tool_definition_to_responses_api_tool_omits_false_defer_loading ();
    ToolsSrcResponsesApiTests.dynamic_tool_to_responses_api_tool_preserves_defer_loading ();
    ToolsSrcResponsesApiTests.mcp_tool_to_deferred_responses_api_tool_sets_defer_loading ();
    ToolsSrcResponsesApiTests.agent_plugin_mcp_tool_uses_fallback_for_oversized_schema ();
    ToolsSrcResponsesApiTests.legacy_mcp_tool_accepts_oversized_schema ();
    ToolsSrcResponsesApiTests.loadable_tool_spec_namespace_serializes_with_deferred_child_tools ();
    ToolsSrcToolConfigTests.request_user_input_modes_follow_default_mode_feature ();
    ToolsSrcToolDefinitionTests.renamed_overrides_name_only ();
    ToolsSrcToolDefinitionTests.into_deferred_drops_output_schema_and_sets_defer_loading ();
    ToolsSrcToolDiscoveryTests.discoverable_tool_enums_use_expected_wire_names ();
    ToolsSrcToolDiscoveryTests.filter_request_plugin_install_discoverable_tools_for_codex_tui_omits_plugins ();
    ToolsSrcToolOutputTests.code_mode_text_preserves_message_content ();
    ToolsSrcToolSearchTests.shared_search_specs_preserve_results_and_release_the_source ();
    ToolsSrcToolSearchTests.top_level_function_search_results_use_the_default_namespace ();
    ToolsSrcToolSearchTests.top_level_custom_tools_are_searchable ();
    ToolsSrcToolSearchTests.default_search_text_uses_model_visible_namespace_metadata_once ();
    ToolsSrcToolSearchTests.mixed_namespaced_function_and_custom_tools_are_searchable ();
    ToolsSrcToolSpecTests.tool_spec_name_covers_all_variants ();
    ToolsSrcToolSpecTests.web_search_config_converts_to_responses_api_types ();
    ToolsSrcToolSpecTests.create_tools_json_for_responses_api_includes_top_level_name ();
    ToolsSrcToolSpecTests.responses_lite_function ();
    ToolsSrcToolSpecTests.responses_lite_groups_default_function_and_custom_tools ();
    ToolsSrcToolSpecTests.responses_lite_preserves_empty_functions_namespace_description ();
    ToolsSrcToolSpecTests.responses_lite_does_not_add_an_empty_functions_namespace ();
    ToolsSrcToolSpecTests.raw_tool_json_matches_value_encoding ();
    ToolsSrcToolSpecTests.namespace_tool_spec_serializes_expected_wire_shape ();
    ToolsSrcToolSpecTests.web_search_tool_spec_serializes_expected_wire_shape ();
    ToolsSrcToolSpecTests.tool_search_tool_spec_serializes_expected_wire_shape ();
    ToolsTestsJsonSchemaPolicyFixtures.json_schema_policy_fixtures_convert_to_responses_tools ();
    ToolsTestsJsonSchemaPolicyFixtures.json_schema_policy_oversized_golden_schema_triggers_compaction ();
    ToolsTestsJsonSchemaPolicyFixtures.load_fixture ();
    ToolsTestsJsonSchemaPolicyFixtures.convert_fixture_tool ();
    ToolsTestsJsonSchemaPolicyFixtures.compact_json_len () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
