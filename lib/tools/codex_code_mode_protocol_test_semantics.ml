(* Completeness deepening round 14 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for
   code-mode-protocol (42 occurrences).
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
let bodied_occurrences = 42
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)

module CodeModeProtocolSrcDescription = struct
  let mcp_call_tool_result_schema () : scenario =
    { name = "mcp_call_tool_result_schema";
      source = "code-mode-protocol/src/description.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ ];
      steps = [ ] }
  let parse_exec_source_without_pragma () : scenario =
    { name = "parse_exec_source_without_pragma";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_exec_source"; "unwrap"; "to_string" ];
      steps = [ (Assert_eq, "parse_exec_source(\"text('hi')\").unwrap(), ParsedExecSource { code: \"text('hi')\".to_string(), yield_time_ms: None, max_output_tokens: None, }") ] }
  let parse_exec_source_with_pragma () : scenario =
    { name = "parse_exec_source_with_pragma";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "parse_exec_source"; "unwrap"; "to_string" ];
      steps = [ (Assert_eq, "parse_exec_source(\"// @exec: {\\\"yield_time_ms\\\": 10}\\ntext('hi')\").unwrap(), ParsedExecSource { code: \"text('hi')\".to_string(), yield_time_ms: Some(10), max_output_tokens: None, }") ] }
  let normalize_identifier_rewrites_invalid_characters () : scenario =
    { name = "normalize_identifier_rewrites_invalid_characters";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "normalize_code_mode_identifier" ];
      steps = [ (Assert_eq, "\"mcp__ologs__get_profile\", normalize_code_mode_identifier(\"mcp__ologs__get_profile\")");
        (Assert_eq, "\"hidden_dynamic_tool\", normalize_code_mode_identifier(\"hidden-dynamic-tool\")") ] }
  let augment_tool_definition_appends_typed_declaration () : scenario =
    { name = "augment_tool_definition_appends_typed_declaration";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "plain"; "augment_tool_definition";
        "contains" ];
      steps = [ (Assert, "description.contains(\"declare const tools\")");
        (Assert, "description.contains( \"hidden_dynamic_tool(args: { city: string; }): Promise<{ ok: boolean; }>;\" )") ] }
  let augment_tool_definition_includes_property_descriptions_as_comments () : scenario =
    { name = "augment_tool_definition_includes_property_descriptions_as_comments";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "plain"; "augment_tool_definition";
        "contains" ];
      steps = [ (Assert, "description.contains( r#\"weather_tool(args: {\n  // look up weather for a given list of locations\n  weather: Array<{ location: string; }>;\n}): Promise<{\n  // human readable weather forecast\n  forecast: string;\n}>;\"# )") ] }
  let code_mode_types_structured_content_result_refs () : scenario =
    { name = "code_mode_types_structured_content_result_refs";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "namespaced"; "mcp_call_tool_result_schema";
        "augment_tool_definition"; "contains" ];
      steps = [ (Assert, "description.contains( \"mcp__sample__search(args: {}): Promise<CallToolResult<{ results: Array<{ id: string; score: number; }>; }>>;\" )") ] }
  let code_mode_only_description_includes_nested_tools () : scenario =
    { name = "code_mode_only_description_includes_nested_tools";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "let"; "build_exec_tool_description_and_definitions"; "to_string";
        "plain"; "new"; "is_empty";
        "contains" ];
      steps = [ (Assert, "definitions.entries.is_empty()");
        (Assert, "description.contains( \"### `foo`\nbar\" )");
        (Assert, "!description.contains(\"do not attempt to use any other tools directly\")") ] }
  let exec_description_mentions_timeout_helpers () : scenario =
    { name = "exec_description_mentions_timeout_helpers";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "let"; "build_exec_tool_description_and_definitions"; "new";
        "contains" ];
      steps = [ (Assert, "description.contains(\"`audio(audioUrlOrItem:\")");
        (Assert, "description.contains(\"`setTimeout(callback: () => void, delayMs?: number)`\")");
        (Assert, "description.contains(\"`clearTimeout(timeoutId?: number)`\")") ] }
  let code_mode_only_definitions_match_full_description () : scenario =
    { name = "code_mode_only_definitions_match_full_description";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "to_string"; "namespaced";
        "mcp_call_tool_result_schema"; "let"; "build_exec_tool_description_and_definitions";
        "matches"; "count"; "contains";
        "iter"; "map"; "as_str";
        "find"; "unwrap"; "join";
        "clone"; "plain"; "filter";
        "starts_with" ];
      steps = [ (Assert_eq, "description.matches(\"## mcp__sample\").count(), 1");
        (Assert, "description.contains(\"## mcp__sample\\nShared namespace guidance.\")");
        (Assert, "description.contains( \"declare const tools: { mcp__sample__alpha_tool(args: { city: string; }): Promise<CallToolResult<{ ok: boolean; }>>; };\" )");
        (Assert, "description.contains( \"declare const tools: { mcp__sample__beta(args: {}): Promise<CallToolResult<{}>>; };\" )");
        (Assert_eq, "definitions .entries .iter() .map(|entry| entry.key.as_str()) .collect::<Vec<_>>(), vec![ \"Namespace instructions: mcp__sample\", \"Tool: tools.mcp__sample__alpha_tool\", \"Tool: tools.mcp__sample__beta\", ]");
        (Assert_eq, "definitions .entries .iter() .map(|entry| entry.description.as_str()) .collect::<Vec<_>>() .join(\"\\n\\n\"), &description[catalog_start..]");
        (Assert_eq, "description.matches(\"## mcp__sample\").count(), 2");
        (Assert_eq, "interleaved_definitions .entries .iter() .filter(|entry| entry.key.starts_with(\"Namespace instructions:\")) .collect::<Vec<_>>(), vec![&definitions.entries[0]],") ] }
  let code_mode_only_description_omits_empty_namespace_sections () : scenario =
    { name = "code_mode_only_description_omits_empty_namespace_sections";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from"; "to_string"; "new";
        "let"; "build_exec_tool_description_and_definitions"; "namespaced";
        "mcp_call_tool_result_schema"; "contains" ];
      steps = [ (Assert, "!description.contains(\"## mcp__sample\")");
        (Assert, "description.contains(\"### `mcp__sample__alpha`\")") ] }
  let code_mode_only_description_renders_shared_mcp_types_once () : scenario =
    { name = "code_mode_only_description_renders_shared_mcp_types_once";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "namespaced"; "augment_tool_definition";
        "let"; "build_exec_tool_description_and_definitions"; "new";
        "matches"; "count" ];
      steps = [ (Assert_eq, "description .matches(\"type CallToolResult<TStructured = { [key: string]: unknown }>\") .count(), 1");
        (Assert_eq, "description.matches(\"Shared MCP Types:\").count(), 1") ] }
  let code_mode_only_description_renders_shared_mcp_types_for_deferred_tools () : scenario =
    { name = "code_mode_only_description_renders_shared_mcp_types_for_deferred_tools";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "namespaced"; "mcp_call_tool_result_schema";
        "let"; "build_exec_tool_description_and_definitions"; "new";
        "contains" ];
      steps = [ (Assert, "description.contains(\"Some deferred nested tools may be omitted\")");
        (Assert, "description.contains(\"Shared MCP Types:\")");
        (Assert, "!description.contains(\"### `mcp__sample__alpha`\")") ] }
  let exec_description_preserves_discovery_guidance_across_catalog_changes () : scenario =
    { name = "exec_description_preserves_discovery_guidance_across_catalog_changes";
      source = "code-mode-protocol/src/description.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "plain"; "from_ref";
        "let"; "build_exec_tool_description_and_definitions"; "new";
        "contains"; "matches"; "count";
        "from" ];
      steps = [ (Assert, "description.contains(\"Some deferred nested tools may be omitted\")");
        (Assert, "description.contains(\"filter `ALL_TOOLS` by `name` and `description`\")");
        (Assert_eq, "description.matches(\"await tools.tool_search(\").count(), usize::from(discovery == DeferredToolDiscovery::RankedSearch),");
        (Assert_eq, "description, empty_catalog_description") ] }
end
module CodeModeProtocolSrcDescriptionOverrideTests = struct
  let exec_override_renders_only_known_literal_placeholders () : scenario =
    { name = "exec_override_renders_only_known_literal_placeholders";
      source = "code-mode-protocol/src/description_override_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "let"; "build_exec_tool_description_and_definitions"; "new";
        "into"; "default"; "starts_with" ];
      steps = [ (Assert_eq, "description, format!( \" \\nDefaults to 10000 ms. 4567 ms.\\n{image_helper}\\n{{{{ unknown }}}} {{{{default_exec_yield_time_ms}}}}\\t \\n\\n{DEFERRED_NESTED_TOOLS_GUIDANCE}\\n\\nShared MCP Types:\\n```ts\\n{MCP_TYPESCRIPT_PREAMBLE}\\n```\" ),");
        (Assert, "image_helper.starts_with(&format!(\"`{}`: \", definitions.helper_signatures))") ] }
  let exec_override_preserves_empty_and_whitespace_only_text () : scenario =
    { name = "exec_override_preserves_empty_and_whitespace_only_text";
      source = "code-mode-protocol/src/description_override_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "build_exec_tool_description_and_definitions"; "new"; "into";
        "default"; "into_iter"; "filter";
        "is_empty"; "join" ];
      steps = [ (Assert_eq, "build_exec_tool_description_and_definitions( &[], &[], &BTreeMap::new(), crate::DEFAULT_EXEC_YIELD_TIME_MS, /*code_mode_only*/ true, ImageDetailVisibility::Visible, DeferredToolDiscovery::Catalog, /*incremental_exec_enabled*/ false, crate::ToolCatalogFormat::Legacy, SchemaComposition::Legacy, Some(&CodeModeToolMessages { exec: Some(ToolMessage { description: Some(description_override.into()), ..Default::default() }), deferred_nested_tools_guidance: Some(\"No deferred tools; omit this.\".into()), mcp_typescript_preamble: Some(\"No MCP tools; omit this.\".into()), ..Default::default() }), ) .0, [ description_override, \"No deferred tools; omit this.\", \"Shared MCP Types:\\n```ts\\nNo MCP tools; omit this.\\n```\" ] .into_iter() .filter(|section| !section.is_empty()) .collect::<Vec<_>>() .join(\"\\n\\n\"),") ] }
  let exec_override_preserves_runtime_sections () : scenario =
    { name = "exec_override_preserves_runtime_sections";
      source = "code-mode-protocol/src/description_override_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "plain"; "namespaced";
        "build_exec_tool_description_and_definitions"; "new"; "into";
        "default"; "map" ];
      steps = [ (Assert_eq, "build_exec_tool_description_and_definitions( &enabled_tools, &deferred_tools, &BTreeMap::new(), crate::DEFAULT_EXEC_YIELD_TIME_MS, code_mode_only, ImageDetailVisibility::Visible, DeferredToolDiscovery::Catalog, /*incremental_exec_enabled*/ false, crate::ToolCatalogFormat::Legacy, SchemaComposition::Legacy, Some(&CodeModeToolMessages { exec: Some(ToolMessage { description: Some(\"\".into()), ..Default::default() }), deferred_nested_tools_guidance: guidance.map(Into::into), mcp_typescript_preamble: preamble.map(Into::into), ..Default::default() }), ) .0, expected,") ] }
  let ranked_search_guidance_honors_overrides () : scenario =
    { name = "ranked_search_guidance_honors_overrides";
      source = "code-mode-protocol/src/description_override_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "plain"; "new";
        "let"; "build_exec_tool_description_and_definitions"; "into";
        "default"; "map" ];
      steps = [ (Assert_eq, "description, expected") ] }
  let mcp_types_stay_stable_when_a_deferred_tool_changes_its_output_schema () : scenario =
    { name = "mcp_types_stay_stable_when_a_deferred_tool_changes_its_output_schema";
      source = "code-mode-protocol/src/description_override_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "plain"; "build_exec_tool_description_and_definitions";
        "from_ref"; "new"; "map";
        "default"; "render" ];
      steps = [ (Assert_eq, "before, render(&tool, preamble)") ] }
  let nested_guidance_survives_catalog_changes_and_respects_overrides () : scenario =
    { name = "nested_guidance_survives_catalog_changes_and_respects_overrides";
      source = "code-mode-protocol/src/description_override_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "plain"; "build_exec_tool_description_and_definitions";
        "new"; "into"; "default";
        "map"; "render"; "contains" ];
      steps = [ (Assert_eq, "prompt, expected");
        (Assert_eq, "prompt, render(&deferred_tools, code_mode_only, guidance)");
        (Assert, "DEFERRED_NESTED_TOOLS_GUIDANCE.contains(\"Tool availability can change between calls\")") ] }
  let exec_catalog_guidance_matches_the_selected_format () : scenario =
    { name = "exec_catalog_guidance_matches_the_selected_format";
      source = "code-mode-protocol/src/description_override_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "let"; "build_exec_tool_description_and_definitions"; "new";
        "lines"; "filter"; "starts_with";
        "join"; "catalog_guidance" ];
      steps = [ (Assert_snapshot, "catalog_guidance(crate::ToolCatalogFormat::Legacy), @r\"\n    - Nested tool methods take either a string or an object as their input argument.\n    - Nested tools return either an object or a string, based on the description.\n    - `ALL_TOOLS`: metadata for the enabled nested tools as `{ name, description }` entries.\n    To find one, filter `ALL_TOOLS` by `name` and `description`.\n    \"");
        (Assert_snapshot, "catalog_guidance(crate::ToolCatalogFormat::Structured), @r\"\n    - Nested tools take a string or an object. Each tool’s signature shows its argument and return types.\n    - `ALL_TOOLS`: metadata for the enabled nested tools as `{ name, description, signature }` entries.\n    To find one, filter `ALL_TOOLS` by `name` and `description`.\n    \"") ] }
  let structured_catalog_guidance_accompanies_custom_exec_descriptions () : scenario =
    { name = "structured_catalog_guidance_accompanies_custom_exec_descriptions";
      source = "code-mode-protocol/src/description_override_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "let"; "build_exec_tool_description_and_definitions"; "new";
        "into"; "default"; "starts_with";
        "contains"; "ends_with" ];
      steps = [ (Assert, "description.starts_with(\"Custom execution guidance.\\n\\n\")");
        (Assert, "description.contains(\"{ name, description, signature }\")");
        (Assert, "description.ends_with(DEFERRED_NESTED_TOOLS_GUIDANCE)") ] }
  let catalog_format_refreshes_custom_exec_descriptions () : scenario =
    { name = "catalog_format_refreshes_custom_exec_descriptions";
      source = "code-mode-protocol/src/description_override_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "helper_signature"; "unwrap"; "into";
        "default"; "build_exec_tool_description_and_definitions"; "new";
        "let"; "render"; "contains" ];
      steps = [ (Assert_eq, "legacy.helper_signatures, original");
        (Assert_ne, "structured.helper_signatures, legacy.helper_signatures");
        (Assert, "!description.contains(\"ALL_TOOLS:signature\")") ] }
end
module CodeModeProtocolSrcJsonSchemaTypesTests = struct
  let render_with_siblings () : scenario =
    { name = "render_with_siblings";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "render_json_schema_to_typescript_with_budget" ];
      steps = [ ] }
  let renders_recursive_local_refs_with_escaped_pointer_segments () : scenario =
    { name = "renders_recursive_local_refs_with_escaped_pointer_segments";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "render_json_schema_to_typescript"; "contains" ];
      steps = [ (Assert, "rendered.contains(\"clauses?: Array<{ query?: string | { clauses?: Array<{\")");
        (Assert, "rendered.contains(\"query?: string | { clauses?: Array<unknown>; };\")") ] }
  let renders_ref_siblings_uri_fragments_and_all_of_precedence () : scenario =
    { name = "renders_ref_siblings_uri_fragments_and_all_of_precedence";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "render_json_schema_to_typescript" ];
      steps = [ (Assert_eq, "render_json_schema_to_typescript(&json!({ \"$ref\": \"#/$defs/Label\", \"enum\": [\"A\"], \"$defs\": { \"Label\": { \"type\": \"string\" } } })), r#\"(string) & (\"A\")\"#");
        (Assert_eq, "render_json_schema_to_typescript(&json!({ \"$ref\": \"#/$defs/Foo%20Bar\", \"$defs\": { \"Foo Bar\": { \"type\": \"string\" } } })), \"string\"");
        (Assert_eq, "render_json_schema_to_typescript(&json!({ \"allOf\": [ { \"$ref\": \"#/$defs/Choice\" }, { \"type\": \"object\", \"properties\": { \"value\": { \"type\": \"string\" } } } ], \"$defs\": { \"Choice\": { \"oneOf\": [{ \"type\": \"string\" }, { \"type\": \"number\" }] } } })), \"(string | number) & { value?: string; }\"") ] }
  let intersection_groups_a_union_but_not_an_operator_inside_a_literal () : scenario =
    { name = "intersection_groups_a_union_but_not_an_operator_inside_a_literal";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "render_with_siblings"; "render_json_schema_to_typescript" ];
      steps = [ (Assert_eq, "render_with_siblings(&schema), r#\"string & \"a | b\" & (\"a | b\" | \"x\")\"#,");
        (Assert_eq, "render_json_schema_to_typescript(&schema), r#\"(\"a | b\") & (\"a | b\" | \"x\")\"#,") ] }
  let any_of_preserves_required_properties_and_array_item_types () : scenario =
    { name = "any_of_preserves_required_properties_and_array_item_types";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "render_json_schema_to_typescript"; "render_with_siblings" ];
      steps = [ (Assert_eq, "render_json_schema_to_typescript(&schema), \"{ emails: unknown[]; } | { phone: string; }\",");
        (Assert_eq, "render_with_siblings(&schema), concat!( \"{ emails?: Array<string>; name: string; } & \", \"({ emails: unknown[]; } | { phone: string; })\", ),") ] }
  let any_of_applies_object_keywords_only_to_the_object_alternative () : scenario =
    { name = "any_of_applies_object_keywords_only_to_the_object_alternative";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "render_with_siblings" ];
      steps = [ (Assert_eq, "render_with_siblings(&schema), \"null | { name?: string; }\"");
        (Assert_eq, "render_with_siblings(&schema), concat!( \"{ name?: string; } & (null | \", \"{ [key: string]: unknown } | object & { [Symbol.iterator]?: never })\", )") ] }
  let nullable_object_keeps_null_when_properties_are_in_all_of () : scenario =
    { name = "nullable_object_keeps_null_when_properties_are_in_all_of";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "render_with_siblings" ];
      steps = [ (Assert_eq, "render_with_siblings(&schema), concat!( \"null | ({ [key: string]: unknown } | object & { [Symbol.iterator]?: never })\", \" & { name?: string; }\", ),") ] }
  let nullable_union_keeps_the_object_type_when_both_branches_describe_its_properties () : scenario =
    { name = "nullable_union_keeps_the_object_type_when_both_branches_describe_its_properties";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "render_with_siblings" ];
      steps = [ (Assert_eq, "render_with_siblings(&schema), concat!( \"({ [key: string]: unknown } | object & { [Symbol.iterator]?: never })\", \" & { id?: string; } | null\", ),") ] }
  let empty_object_properties_do_not_require_an_index_signature_in_a_composition () : scenario =
    { name = "empty_object_properties_do_not_require_an_index_signature_in_a_composition";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "render_with_siblings" ];
      steps = [ (Assert_eq, "render_with_siblings(&schema), concat!( \"({ [key: string]: unknown } | object & { [Symbol.iterator]?: never })\", \" & { id: string; }\", ),") ] }
  let any_of_and_all_of_can_require_properties_declared_by_a_sibling () : scenario =
    { name = "any_of_and_all_of_can_require_properties_declared_by_a_sibling";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "render_with_siblings" ];
      steps = [ (Assert_eq, "render_with_siblings(&schema), format!( \"{{ email?: string; name?: string; phone?: string; }} & \\\n             ({{ email: unknown; }} & {open} | {{ phone: unknown; }} & {open}) & \\\n             {{ name: unknown; }} & {open}\" )") ] }
  let required_additional_property_uses_its_schema_type () : scenario =
    { name = "required_additional_property_uses_its_schema_type";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "render_with_siblings" ];
      steps = [ (Assert_eq, "render_with_siblings(&schema), concat!( \"({ [key: string]: unknown } | object & { [Symbol.iterator]?: never })\", \" & { count: number; [key: string]: number; }\", ),") ] }
  let closed_empty_object_excludes_primitives_in_an_intersection () : scenario =
    { name = "closed_empty_object_excludes_primitives_in_an_intersection";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "render_with_siblings" ];
      steps = [ (Assert_eq, "render_with_siblings(&schema), concat!( \"Record<string, never> & (string | { [key: string]: unknown }\", \" | object & { [Symbol.iterator]?: never })\", ),") ] }
  let leaves_local_refs_under_nested_schema_resources_unresolved () : scenario =
    { name = "leaves_local_refs_under_nested_schema_resources_unresolved";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "render_json_schema_to_typescript" ];
      steps = [ (Assert_eq, "render_json_schema_to_typescript(&schema), \"{ nested?: { value?: unknown; }; }\"") ] }
  let bounds_expansions_without_charging_dangling_refs () : scenario =
    { name = "bounds_expansions_without_charging_dangling_refs";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "map"; "insert"; "to_string";
        "render_json_schema_to_typescript"; "contains"; "matches";
        "count" ];
      steps = [ (Assert, "rendered.contains(\"z_valid?: string;\")");
        (Assert_eq, "rendered.matches(\"string\").count(), MAX_TOTAL_LOCAL_REF_EXPANSIONS");
        (Assert_eq, "rendered.matches(\"unknown\").count(), 2") ] }
  let repeated_large_ref_expansions_exhaust_render_work_budget () : scenario =
    { name = "repeated_large_ref_expansions_exhaust_render_work_budget";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "map"; "repeat"; "new";
        "render"; "unknown" ];
      steps = [ (Assert_eq, "renderer.render(&schema), TypeExpression::unknown()");
        (Assert, "renderer.render_work_budget_exhausted") ] }
  let oversized_ref_literal_exhausts_render_work_budget () : scenario =
    { name = "oversized_ref_literal_exhausts_render_work_budget";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "new"; "render";
        "unknown" ];
      steps = [ (Assert_eq, "renderer.render(&schema), TypeExpression::unknown()");
        (Assert, "renderer.render_work_budget_exhausted") ] }
  let rendered_schema_has_a_hard_size_cap () : scenario =
    { name = "rendered_schema_has_a_hard_size_cap";
      source = "code-mode-protocol/src/json_schema_types_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "render_json_schema_to_typescript" ];
      steps = [ (Assert_eq, "render_json_schema_to_typescript(&schema), \"unknown\"") ] }
end
module CodeModeProtocolSrcRuntimeTests = struct
  let code_mode_host_duration_survives_runtime_serialization () : scenario =
    { name = "code_mode_host_duration_survives_runtime_serialization";
      source = "code-mode-protocol/src/runtime_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "new"; "clone";
        "from_nanos"; "to_value"; "expect" ];
      steps = [ (Expect, "serialize response");
        (Assert_eq, "serde_json::from_value::<RuntimeResponse>(payload).expect(\"deserialize response\"), expected");
        (Expect, "deserialize response") ] }
end
module CodeModeProtocolSrcSessionTests = struct
  let started_cell_preserves_remote_initial_response_errors () : scenario =
    { name = "started_cell_preserves_remote_initial_response_errors";
      source = "code-mode-protocol/src/session_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "let"; "channel"; "send";
        "to_string"; "expect"; "from_result_receiver";
        "new"; "initial_response" ];
      steps = [ (Expect, "initial response receiver should be open");
        (Assert_eq, "started.initial_response().await, Err(\"remote runtime failed\".to_string())") ] }
end
let all_scenarios : scenario list =
  [ CodeModeProtocolSrcDescription.mcp_call_tool_result_schema ();
    CodeModeProtocolSrcDescription.parse_exec_source_without_pragma ();
    CodeModeProtocolSrcDescription.parse_exec_source_with_pragma ();
    CodeModeProtocolSrcDescription.normalize_identifier_rewrites_invalid_characters ();
    CodeModeProtocolSrcDescription.augment_tool_definition_appends_typed_declaration ();
    CodeModeProtocolSrcDescription.augment_tool_definition_includes_property_descriptions_as_comments ();
    CodeModeProtocolSrcDescription.code_mode_types_structured_content_result_refs ();
    CodeModeProtocolSrcDescription.code_mode_only_description_includes_nested_tools ();
    CodeModeProtocolSrcDescription.exec_description_mentions_timeout_helpers ();
    CodeModeProtocolSrcDescription.code_mode_only_definitions_match_full_description ();
    CodeModeProtocolSrcDescription.code_mode_only_description_omits_empty_namespace_sections ();
    CodeModeProtocolSrcDescription.code_mode_only_description_renders_shared_mcp_types_once ();
    CodeModeProtocolSrcDescription.code_mode_only_description_renders_shared_mcp_types_for_deferred_tools ();
    CodeModeProtocolSrcDescription.exec_description_preserves_discovery_guidance_across_catalog_changes ();
    CodeModeProtocolSrcDescriptionOverrideTests.exec_override_renders_only_known_literal_placeholders ();
    CodeModeProtocolSrcDescriptionOverrideTests.exec_override_preserves_empty_and_whitespace_only_text ();
    CodeModeProtocolSrcDescriptionOverrideTests.exec_override_preserves_runtime_sections ();
    CodeModeProtocolSrcDescriptionOverrideTests.ranked_search_guidance_honors_overrides ();
    CodeModeProtocolSrcDescriptionOverrideTests.mcp_types_stay_stable_when_a_deferred_tool_changes_its_output_schema ();
    CodeModeProtocolSrcDescriptionOverrideTests.nested_guidance_survives_catalog_changes_and_respects_overrides ();
    CodeModeProtocolSrcDescriptionOverrideTests.exec_catalog_guidance_matches_the_selected_format ();
    CodeModeProtocolSrcDescriptionOverrideTests.structured_catalog_guidance_accompanies_custom_exec_descriptions ();
    CodeModeProtocolSrcDescriptionOverrideTests.catalog_format_refreshes_custom_exec_descriptions ();
    CodeModeProtocolSrcJsonSchemaTypesTests.render_with_siblings ();
    CodeModeProtocolSrcJsonSchemaTypesTests.renders_recursive_local_refs_with_escaped_pointer_segments ();
    CodeModeProtocolSrcJsonSchemaTypesTests.renders_ref_siblings_uri_fragments_and_all_of_precedence ();
    CodeModeProtocolSrcJsonSchemaTypesTests.intersection_groups_a_union_but_not_an_operator_inside_a_literal ();
    CodeModeProtocolSrcJsonSchemaTypesTests.any_of_preserves_required_properties_and_array_item_types ();
    CodeModeProtocolSrcJsonSchemaTypesTests.any_of_applies_object_keywords_only_to_the_object_alternative ();
    CodeModeProtocolSrcJsonSchemaTypesTests.nullable_object_keeps_null_when_properties_are_in_all_of ();
    CodeModeProtocolSrcJsonSchemaTypesTests.nullable_union_keeps_the_object_type_when_both_branches_describe_its_properties ();
    CodeModeProtocolSrcJsonSchemaTypesTests.empty_object_properties_do_not_require_an_index_signature_in_a_composition ();
    CodeModeProtocolSrcJsonSchemaTypesTests.any_of_and_all_of_can_require_properties_declared_by_a_sibling ();
    CodeModeProtocolSrcJsonSchemaTypesTests.required_additional_property_uses_its_schema_type ();
    CodeModeProtocolSrcJsonSchemaTypesTests.closed_empty_object_excludes_primitives_in_an_intersection ();
    CodeModeProtocolSrcJsonSchemaTypesTests.leaves_local_refs_under_nested_schema_resources_unresolved ();
    CodeModeProtocolSrcJsonSchemaTypesTests.bounds_expansions_without_charging_dangling_refs ();
    CodeModeProtocolSrcJsonSchemaTypesTests.repeated_large_ref_expansions_exhaust_render_work_budget ();
    CodeModeProtocolSrcJsonSchemaTypesTests.oversized_ref_literal_exhausts_render_work_budget ();
    CodeModeProtocolSrcJsonSchemaTypesTests.rendered_schema_has_a_hard_size_cap ();
    CodeModeProtocolSrcRuntimeTests.code_mode_host_duration_survives_runtime_serialization ();
    CodeModeProtocolSrcSessionTests.started_cell_preserves_remote_initial_response_errors () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
