(* Completeness deepening round 22 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export layers are closed, so this round opens
   the derive layer -- every #[derive(...)] and
   #[cfg_attr(..., derive(...))] attribute, the
   trait surface each owning-crate type declares.
   Masked census over the 18 owning crates (upstream
   52baeae; string/comment/char-literal masked)
   finds 823 derive declarations (813 direct, 10
   cfg_attr(test, ...); 276 source files; 2,492
   trait slots over 19 distinct trait paths;
   owners 603 struct / 220 enum; Clone 526, Debug
   523, PartialEq 368, Eq 277, Deserialize 254,
   Serialize 203, Default 148, Copy 142), every one
   a single line at line start (after indent), so
   the denominator has no inline remainder.  This
   module bodies the remaining 9 crates share (182
   occurrences) semantic 1:1: each declaration is
   a real binding returning its source, attribute
   header verbatim, cfg condition ("" when direct),
   ordered trait paths, owner kind and owner
   declaration header verbatim (whitespace
   collapsed).  Nine identical (source, header,
   owner) triples in multi_agents_tests.rs are
   bodied as nine bindings.  Host effects stay
   with the caller via [run]'s check callback.
   ococ overlap: ococ has no derive surface;
   registered only, no replacement.  Private [use]
   imports and sibling attributes (serde/cfg) are
   later layers and are not claimed here. *)

type derive_decl = {
  source : string; header : string;
  condition : string; traits : string list;
  owner_kind : string; owner : string; }
let bodied_occurrences = 182
let run ~check decl = check decl
let count_kind kind decls =
  List.length (List.filter (fun d -> d.owner_kind = kind) decls)
let has_trait trait decl = List.mem trait decl.traits
let count_trait trait decls =
  List.length (List.filter (has_trait trait) decls)
let conditional decls =
  List.filter (fun d -> d.condition <> "") decls
let total_traits_of decls =
  List.fold_left (fun acc d -> acc + List.length d.traits) 0 decls
let owner_name decl =
  let o = decl.owner in
  let rec find kw i =
    let k = String.length kw in
    if i + k > String.length o then None
    else if String.sub o i k = kw then Some (i + k)
    else find kw (i + 1)
  in
  let start =
    match find "struct " 0 with
    | Some i -> i
    | None -> (match find "enum " 0 with Some i -> i | None -> 0)
  in
  let rec stop i =
    if i >= String.length o then i
    else
      match o.[i] with
      | ' ' | '<' | '(' | '{' | ';' -> i
      | _ -> stop (i + 1)
  in
  String.sub o start (stop start - start)
let find_owner name decls =
  List.filter (fun d -> owner_name d = name) decls


module ToolsSrcCodeMode = struct
  let derive_code_mode_schema_options () : derive_decl =
    { source = "tools/src/code_mode.rs";
      header = "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct CodeModeSchemaOptions {" }
  let all = [
    derive_code_mode_schema_options ();
  ]
end

module ToolsSrcFunctionCallError = struct
  let derive_function_call_error () : derive_decl =
    { source = "tools/src/function_call_error.rs";
      header = "#[derive(Debug, Error, PartialEq)]"; condition = "";
      traits = ["Debug"; "Error"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum FunctionCallError {" }
  let all = [
    derive_function_call_error ();
  ]
end

module ToolsSrcFunctionsNamespaceFunctionPrefixes = struct
  let derive_functions_namespace_function_prefixes () : derive_decl =
    { source = "tools/src/functions_namespace_function_prefixes.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub struct FunctionsNamespaceFunctionPrefixes(BTreeMap<String, String>);" }
  let all = [
    derive_functions_namespace_function_prefixes ();
  ]
end

module ToolsSrcIndirectNamespacePrefixes = struct
  let derive_indirect_namespace_prefix_conflict () : derive_decl =
    { source = "tools/src/indirect_namespace_prefixes.rs";
      header = "#[derive(Debug, thiserror::Error)]"; condition = "";
      traits = ["Debug"; "thiserror::Error"]; owner_kind = "struct";
      owner = "pub struct IndirectNamespacePrefixConflict {" }
  let all = [
    derive_indirect_namespace_prefix_conflict ();
  ]
end

module ToolsSrcJsonSchema = struct
  let derive_definition_pointer () : derive_decl =
    { source = "tools/src/json_schema.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, PartialOrd, Ord)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "PartialOrd"; "Ord"]; owner_kind = "struct";
      owner = "struct DefinitionPointer {" }
  let all = [
    derive_definition_pointer ();
  ]
end

module ToolsSrcOutputSchema = struct
  let derive_tool_output_schema () : derive_decl =
    { source = "tools/src/output_schema.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub struct ToolOutputSchema(OutputSchemaStorage);" }
  let derive_output_schema_storage () : derive_decl =
    { source = "tools/src/output_schema.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "enum";
      owner = "enum OutputSchemaStorage {" }
  let all = [
    derive_tool_output_schema (); derive_output_schema_storage ();
  ]
end

module ToolsSrcRequestPluginInstall = struct
  let derive_request_plugin_install_args () : derive_decl =
    { source = "tools/src/request_plugin_install.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct RequestPluginInstallArgs {" }
  let derive_request_plugin_install_result () : derive_decl =
    { source = "tools/src/request_plugin_install.rs";
      header = "#[derive(Debug, Serialize, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Serialize"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct RequestPluginInstallResult {" }
  let derive_request_plugin_install_meta () : derive_decl =
    { source = "tools/src/request_plugin_install.rs";
      header = "#[derive(Debug, Serialize, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Serialize"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct RequestPluginInstallMeta<'a> {" }
  let all = [
    derive_request_plugin_install_args (); derive_request_plugin_install_result (); derive_request_plugin_install_meta ();
  ]
end

module ToolsSrcResponsesApi = struct
  let derive_freeform_tool () : derive_decl =
    { source = "tools/src/responses_api.rs";
      header = "#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "Deserialize"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct FreeformTool {" }
  let derive_freeform_tool_format () : derive_decl =
    { source = "tools/src/responses_api.rs";
      header = "#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "Deserialize"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct FreeformToolFormat {" }
  let derive_responses_api_tool () : derive_decl =
    { source = "tools/src/responses_api.rs";
      header = "#[derive(Debug, Clone, Serialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ResponsesApiTool {" }
  let derive_loadable_tool_spec () : derive_decl =
    { source = "tools/src/responses_api.rs";
      header = "#[derive(Debug, Clone, Serialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum LoadableToolSpec {" }
  let derive_responses_api_namespace () : derive_decl =
    { source = "tools/src/responses_api.rs";
      header = "#[derive(Debug, Clone, Serialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ResponsesApiNamespace {" }
  let derive_responses_api_namespace_tool () : derive_decl =
    { source = "tools/src/responses_api.rs";
      header = "#[derive(Debug, Clone, Serialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum ResponsesApiNamespaceTool {" }
  let all = [
    derive_freeform_tool (); derive_freeform_tool_format (); derive_responses_api_tool (); derive_loadable_tool_spec ();
    derive_responses_api_namespace (); derive_responses_api_namespace_tool ();
  ]
end

module ToolsSrcToolCall = struct
  let derive_conversation_history () : derive_decl =
    { source = "tools/src/tool_call.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct ConversationHistory {" }
  let derive_extension_turn_item () : derive_decl =
    { source = "tools/src/tool_call.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub struct ExtensionTurnItem {" }
  let derive_tool_environment () : derive_decl =
    { source = "tools/src/tool_call.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct ToolEnvironment<'call> {" }
  let derive_noop_turn_item_emitter () : derive_decl =
    { source = "tools/src/tool_call.rs";
      header = "#[derive(Debug, Default, Clone, Copy)]"; condition = "";
      traits = ["Debug"; "Default"; "Clone"; "Copy"]; owner_kind = "struct";
      owner = "pub struct NoopTurnItemEmitter;" }
  let derive_tool_call_source () : derive_decl =
    { source = "tools/src/tool_call.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum ToolCallSource {" }
  let derive_tool_call () : derive_decl =
    { source = "tools/src/tool_call.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct ToolCall<'call> {" }
  let all = [
    derive_conversation_history (); derive_extension_turn_item (); derive_tool_environment (); derive_noop_turn_item_emitter ();
    derive_tool_call_source (); derive_tool_call ();
  ]
end

module ToolsSrcToolConfig = struct
  let derive_tool_environment_mode () : derive_decl =
    { source = "tools/src/tool_config.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum ToolEnvironmentMode {" }
  let all = [
    derive_tool_environment_mode ();
  ]
end

module ToolsSrcToolDefinition = struct
  let derive_tool_definition () : derive_decl =
    { source = "tools/src/tool_definition.rs";
      header = "#[derive(Debug, PartialEq)]"; condition = "";
      traits = ["Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ToolDefinition {" }
  let all = [
    derive_tool_definition ();
  ]
end

module ToolsSrcToolDiscovery = struct
  let derive_tool_search_source_info () : derive_decl =
    { source = "tools/src/tool_discovery.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct ToolSearchSourceInfo {" }
  let derive_discoverable_tool_type () : derive_decl =
    { source = "tools/src/tool_discovery.rs";
      header = "#[derive(Clone, Copy, Debug, Deserialize, Serialize, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Deserialize"; "Serialize"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum DiscoverableToolType {" }
  let derive_discoverable_tool_action () : derive_decl =
    { source = "tools/src/tool_discovery.rs";
      header = "#[derive(Clone, Copy, Debug, Deserialize, Serialize, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Deserialize"; "Serialize"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum DiscoverableToolAction {" }
  let derive_discoverable_tool () : derive_decl =
    { source = "tools/src/tool_discovery.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum DiscoverableTool {" }
  let derive_discoverable_connector_info () : derive_decl =
    { source = "tools/src/tool_discovery.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct DiscoverableConnectorInfo {" }
  let derive_discoverable_plugin_info () : derive_decl =
    { source = "tools/src/tool_discovery.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct DiscoverablePluginInfo {" }
  let derive_request_plugin_install_entry () : derive_decl =
    { source = "tools/src/tool_discovery.rs";
      header = "#[derive(Clone, Debug, Serialize, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Serialize"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct RequestPluginInstallEntry {" }
  let derive_list_available_plugins_to_install_result () : derive_decl =
    { source = "tools/src/tool_discovery.rs";
      header = "#[derive(Clone, Debug, Serialize, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Serialize"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct ListAvailablePluginsToInstallResult {" }
  let all = [
    derive_tool_search_source_info (); derive_discoverable_tool_type (); derive_discoverable_tool_action (); derive_discoverable_tool ();
    derive_discoverable_connector_info (); derive_discoverable_plugin_info (); derive_request_plugin_install_entry (); derive_list_available_plugins_to_install_result ();
  ]
end

module ToolsSrcToolExecutor = struct
  let derive_tool_exposures () : derive_decl =
    { source = "tools/src/tool_executor.rs";
      header = "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ToolExposures: u8 {" }
  let derive_tool_exposure () : derive_decl =
    { source = "tools/src/tool_executor.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum ToolExposure {" }
  let all = [
    derive_tool_exposures (); derive_tool_exposure ();
  ]
end

module ToolsSrcToolOutput = struct
  let derive_json_tool_output () : derive_decl =
    { source = "tools/src/tool_output.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct JsonToolOutput {" }
  let all = [
    derive_json_tool_output ();
  ]
end

module ToolsSrcToolPayload = struct
  let derive_tool_payload () : derive_decl =
    { source = "tools/src/tool_payload.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum ToolPayload {" }
  let all = [
    derive_tool_payload ();
  ]
end

module ToolsSrcToolSearch = struct
  let derive_tool_search_entry () : derive_decl =
    { source = "tools/src/tool_search.rs";
      header = "#[derive(Clone, PartialEq)]"; condition = "";
      traits = ["Clone"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ToolSearchEntry {" }
  let derive_tool_search_info () : derive_decl =
    { source = "tools/src/tool_search.rs";
      header = "#[derive(Clone, PartialEq)]"; condition = "";
      traits = ["Clone"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ToolSearchInfo {" }
  let all = [
    derive_tool_search_entry (); derive_tool_search_info ();
  ]
end

module ToolsSrcToolSpec = struct
  let derive_tool_spec () : derive_decl =
    { source = "tools/src/tool_spec.rs";
      header = "#[derive(Debug, Clone, Serialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum ToolSpec {" }
  let derive_responses_api_web_search_filters () : derive_decl =
    { source = "tools/src/tool_spec.rs";
      header = "#[derive(Debug, Clone, Serialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ResponsesApiWebSearchFilters {" }
  let derive_responses_api_web_search_user_location () : derive_decl =
    { source = "tools/src/tool_spec.rs";
      header = "#[derive(Debug, Clone, Serialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ResponsesApiWebSearchUserLocation {" }
  let all = [
    derive_tool_spec (); derive_responses_api_web_search_filters (); derive_responses_api_web_search_user_location ();
  ]
end

module ToolsSrcJsonSchemaTraversal = struct
  let derive_definition_traversal () : derive_decl =
    { source = "tools/src/json_schema/traversal.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(super) enum DefinitionTraversal {" }
  let all = [
    derive_definition_traversal ();
  ]
end

module ToolsSrcJsonSchemaTypes = struct
  let derive_json_schema_primitive_type () : derive_decl =
    { source = "tools/src/json_schema/types.rs";
      header = "#[derive(Debug, Clone, Copy, Serialize, Deserialize, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "Serialize"; "Deserialize"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum JsonSchemaPrimitiveType {" }
  let derive_json_schema_type () : derive_decl =
    { source = "tools/src/json_schema/types.rs";
      header = "#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "Deserialize"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum JsonSchemaType {" }
  let derive_code_mode_schema_hint () : derive_decl =
    { source = "tools/src/json_schema/types.rs";
      header = "#[derive(Debug, Clone, Default, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Default"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct CodeModeSchemaHint {" }
  let derive_json_schema () : derive_decl =
    { source = "tools/src/json_schema/types.rs";
      header = "#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Default"; "Serialize"; "Deserialize"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct JsonSchema {" }
  let derive_additional_properties () : derive_decl =
    { source = "tools/src/json_schema/types.rs";
      header = "#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "Deserialize"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum AdditionalProperties {" }
  let all = [
    derive_json_schema_primitive_type (); derive_json_schema_type (); derive_code_mode_schema_hint (); derive_json_schema ();
    derive_additional_properties ();
  ]
end

module ToolsTestsJsonSchemaPolicyFixtures = struct
  let derive_fixture_file () : derive_decl =
    { source = "tools/tests/json_schema_policy_fixtures.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct FixtureFile {" }
  let derive_fixture_tool () : derive_decl =
    { source = "tools/tests/json_schema_policy_fixtures.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct FixtureTool {" }
  let derive_expected_value () : derive_decl =
    { source = "tools/tests/json_schema_policy_fixtures.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct ExpectedValue {" }
  let all = [
    derive_fixture_file (); derive_fixture_tool (); derive_expected_value ();
  ]
end

module ApplyPatchSrcFileUpdate = struct
  let derive_apply_patch_file_update () : derive_decl =
    { source = "apply-patch/src/file_update.rs";
      header = "#[derive(Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ApplyPatchFileUpdate {" }
  let all = [
    derive_apply_patch_file_update ();
  ]
end

module ApplyPatchSrcInvocation = struct
  let derive_apply_patch_shell () : derive_decl =
    { source = "apply-patch/src/invocation.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "enum ApplyPatchShell {" }
  let derive_maybe_apply_patch () : derive_decl =
    { source = "apply-patch/src/invocation.rs";
      header = "#[derive(Debug, PartialEq)]"; condition = "";
      traits = ["Debug"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum MaybeApplyPatch {" }
  let derive_extract_heredoc_error () : derive_decl =
    { source = "apply-patch/src/invocation.rs";
      header = "#[derive(Debug, PartialEq)]"; condition = "";
      traits = ["Debug"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum ExtractHeredocError {" }
  let all = [
    derive_apply_patch_shell (); derive_maybe_apply_patch (); derive_extract_heredoc_error ();
  ]
end

module ApplyPatchSrcLib = struct
  let derive_apply_patch_options () : derive_decl =
    { source = "apply-patch/src/lib.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ApplyPatchOptions {" }
  let derive_apply_patch_error () : derive_decl =
    { source = "apply-patch/src/lib.rs";
      header = "#[derive(Debug, Error, PartialEq)]"; condition = "";
      traits = ["Debug"; "Error"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum ApplyPatchError {" }
  let derive_io_error () : derive_decl =
    { source = "apply-patch/src/lib.rs";
      header = "#[derive(Debug, Error)]"; condition = "";
      traits = ["Debug"; "Error"]; owner_kind = "struct";
      owner = "pub struct IoError {" }
  let derive_apply_patch_args () : derive_decl =
    { source = "apply-patch/src/lib.rs";
      header = "#[derive(Debug, PartialEq)]"; condition = "";
      traits = ["Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ApplyPatchArgs {" }
  let derive_apply_patch_file_change () : derive_decl =
    { source = "apply-patch/src/lib.rs";
      header = "#[derive(Debug, PartialEq)]"; condition = "";
      traits = ["Debug"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum ApplyPatchFileChange {" }
  let derive_maybe_apply_patch_verified () : derive_decl =
    { source = "apply-patch/src/lib.rs";
      header = "#[derive(Debug, PartialEq)]"; condition = "";
      traits = ["Debug"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum MaybeApplyPatchVerified {" }
  let derive_apply_patch_action () : derive_decl =
    { source = "apply-patch/src/lib.rs";
      header = "#[derive(Debug, PartialEq)]"; condition = "";
      traits = ["Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ApplyPatchAction {" }
  let derive_applied_patch_delta () : derive_decl =
    { source = "apply-patch/src/lib.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct AppliedPatchDelta {" }
  let derive_applied_patch_change () : derive_decl =
    { source = "apply-patch/src/lib.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct AppliedPatchChange {" }
  let derive_applied_patch_file_change () : derive_decl =
    { source = "apply-patch/src/lib.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum AppliedPatchFileChange {" }
  let derive_apply_patch_failure () : derive_decl =
    { source = "apply-patch/src/lib.rs";
      header = "#[derive(Debug, Error)]"; condition = "";
      traits = ["Debug"; "Error"]; owner_kind = "struct";
      owner = "pub struct ApplyPatchFailure {" }
  let all = [
    derive_apply_patch_options (); derive_apply_patch_error (); derive_io_error (); derive_apply_patch_args ();
    derive_apply_patch_file_change (); derive_maybe_apply_patch_verified (); derive_apply_patch_action (); derive_applied_patch_delta ();
    derive_applied_patch_change (); derive_applied_patch_file_change (); derive_apply_patch_failure ();
  ]
end

module ApplyPatchSrcParser = struct
  let derive_parse_error () : derive_decl =
    { source = "apply-patch/src/parser.rs";
      header = "#[derive(Debug, PartialEq, Error, Clone)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Error"; "Clone"]; owner_kind = "enum";
      owner = "pub enum ParseError {" }
  let derive_hunk () : derive_decl =
    { source = "apply-patch/src/parser.rs";
      header = "#[derive(Debug, PartialEq, Clone)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Clone"]; owner_kind = "enum";
      owner = "pub enum Hunk {" }
  let derive_update_file_chunk () : derive_decl =
    { source = "apply-patch/src/parser.rs";
      header = "#[derive(Debug, Default, PartialEq, Clone)]"; condition = "";
      traits = ["Debug"; "Default"; "PartialEq"; "Clone"]; owner_kind = "struct";
      owner = "pub struct UpdateFileChunk {" }
  let all = [
    derive_parse_error (); derive_hunk (); derive_update_file_chunk ();
  ]
end

module ApplyPatchSrcStreamingParser = struct
  let derive_streaming_patch_parser () : derive_decl =
    { source = "apply-patch/src/streaming_parser.rs";
      header = "#[derive(Debug, Default, Clone)]"; condition = "";
      traits = ["Debug"; "Default"; "Clone"]; owner_kind = "struct";
      owner = "pub struct StreamingPatchParser {" }
  let derive_streaming_parser_state () : derive_decl =
    { source = "apply-patch/src/streaming_parser.rs";
      header = "#[derive(Debug, Default, Clone)]"; condition = "";
      traits = ["Debug"; "Default"; "Clone"]; owner_kind = "struct";
      owner = "struct StreamingParserState {" }
  let derive_streaming_parser_mode () : derive_decl =
    { source = "apply-patch/src/streaming_parser.rs";
      header = "#[derive(Debug, Default, Clone, Copy)]"; condition = "";
      traits = ["Debug"; "Default"; "Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum StreamingParserMode {" }
  let all = [
    derive_streaming_patch_parser (); derive_streaming_parser_state (); derive_streaming_parser_mode ();
  ]
end

module ApplyPatchSrcTextFile = struct
  let derive_line_ending () : derive_decl =
    { source = "apply-patch/src/text_file.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum LineEnding {" }
  let all = [
    derive_line_ending ();
  ]
end

module ApplyPatchTestsSuiteScenarios = struct
  let derive_entry () : derive_decl =
    { source = "apply-patch/tests/suite/scenarios.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "enum Entry {" }
  let all = [
    derive_entry ();
  ]
end

module FileSystemSrcEnvironmentAccessor = struct
  let derive_environment_access_key () : derive_decl =
    { source = "file-system/src/environment_accessor.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct EnvironmentAccessKey {" }
  let all = [
    derive_environment_access_key ();
  ]
end

module FileSystemSrcFindUp = struct
  let derive_find_up_error_policy () : derive_decl =
    { source = "file-system/src/find_up.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum FindUpErrorPolicy {" }
  let all = [
    derive_find_up_error_policy ();
  ]
end

module FileSystemSrcLib = struct
  let derive_read_file_options () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ReadFileOptions {" }
  let derive_write_file_options () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct WriteFileOptions {" }
  let derive_get_metadata_options () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct GetMetadataOptions {" }
  let derive_create_directory_options () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct CreateDirectoryOptions {" }
  let derive_remove_options () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct RemoveOptions {" }
  let derive_copy_options () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct CopyOptions {" }
  let derive_file_metadata () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Debug, Deserialize, Eq, PartialEq, Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Deserialize"; "Eq"; "PartialEq"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct FileMetadata {" }
  let derive_read_directory_entry () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ReadDirectoryEntry {" }
  let derive_walk_options () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq, serde::Deserialize, serde::Serialize)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"; "serde::Deserialize"; "serde::Serialize"]; owner_kind = "struct";
      owner = "pub struct WalkOptions {" }
  let derive_walk_entry_kind () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq, serde::Deserialize, serde::Serialize)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"; "serde::Deserialize"; "serde::Serialize"]; owner_kind = "enum";
      owner = "pub enum WalkEntryKind {" }
  let derive_walk_entry () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq, serde::Deserialize, serde::Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"; "serde::Deserialize"; "serde::Serialize"]; owner_kind = "struct";
      owner = "pub struct WalkEntry {" }
  let derive_walk_error () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq, serde::Deserialize, serde::Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"; "serde::Deserialize"; "serde::Serialize"]; owner_kind = "struct";
      owner = "pub struct WalkError {" }
  let derive_walk_outcome () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Debug, Default, Eq, PartialEq, serde::Deserialize, serde::Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Default"; "Eq"; "PartialEq"; "serde::Deserialize"; "serde::Serialize"]; owner_kind = "struct";
      owner = "pub struct WalkOutcome {" }
  let derive_exec_file_system_path () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq, Serialize, Deserialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum ExecFileSystemPath {" }
  let derive_exec_file_system_sandbox_entry () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq, Serialize, Deserialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct ExecFileSystemSandboxEntry {" }
  let derive_exec_managed_file_system_permissions () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq, Serialize, Deserialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum ExecManagedFileSystemPermissions {" }
  let derive_exec_permission_profile () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq, Serialize, Deserialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum ExecPermissionProfile {" }
  let derive_windows_sandbox_selection () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq, Serialize, Deserialize)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "Eq"; "PartialEq"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum WindowsSandboxSelection {" }
  let derive_file_system_sandbox_context () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq, Serialize, Deserialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct FileSystemSandboxContext {" }
  let derive_wire_file_system_sandbox_context () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Serialize, Deserialize)]"; condition = "";
      traits = ["Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct WireFileSystemSandboxContext {" }
  let derive_wire_file_system_policy_context () : derive_decl =
    { source = "file-system/src/lib.rs";
      header = "#[derive(Serialize, Deserialize)]"; condition = "";
      traits = ["Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "struct WireFileSystemPolicyContext {" }
  let all = [
    derive_read_file_options (); derive_write_file_options (); derive_get_metadata_options (); derive_create_directory_options ();
    derive_remove_options (); derive_copy_options (); derive_file_metadata (); derive_read_directory_entry ();
    derive_walk_options (); derive_walk_entry_kind (); derive_walk_entry (); derive_walk_error ();
    derive_walk_outcome (); derive_exec_file_system_path (); derive_exec_file_system_sandbox_entry (); derive_exec_managed_file_system_permissions ();
    derive_exec_permission_profile (); derive_windows_sandbox_selection (); derive_file_system_sandbox_context (); derive_wire_file_system_sandbox_context ();
    derive_wire_file_system_policy_context ();
  ]
end

module FileSystemSrcLocalLogs = struct
  let derive_local_logs_dir () : derive_decl =
    { source = "file-system/src/local_logs.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub struct LocalLogsDir {" }
  let derive_local_logs_dir_lock () : derive_decl =
    { source = "file-system/src/local_logs.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "struct LocalLogsDirLock {" }
  let all = [
    derive_local_logs_dir (); derive_local_logs_dir_lock ();
  ]
end

module FileSearchSrcCli = struct
  let derive_cli () : derive_decl =
    { source = "file-search/src/cli.rs";
      header = "#[derive(Parser)]"; condition = "";
      traits = ["Parser"]; owner_kind = "struct";
      owner = "pub struct Cli {" }
  let all = [
    derive_cli ();
  ]
end

module FileSearchSrcLib = struct
  let derive_file_match () : derive_decl =
    { source = "file-search/src/lib.rs";
      header = "#[derive(Debug, Clone, Serialize, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct FileMatch {" }
  let derive_match_type () : derive_decl =
    { source = "file-search/src/lib.rs";
      header = "#[derive(Debug, Clone, Copy, Serialize, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "Serialize"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum MatchType {" }
  let derive_file_search_results () : derive_decl =
    { source = "file-search/src/lib.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "pub struct FileSearchResults {" }
  let derive_file_search_snapshot () : derive_decl =
    { source = "file-search/src/lib.rs";
      header = "#[derive(Debug, Clone, Serialize, PartialEq, Eq, Default)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "PartialEq"; "Eq"; "Default"]; owner_kind = "struct";
      owner = "pub struct FileSearchSnapshot {" }
  let derive_index_unit () : derive_decl =
    { source = "file-search/src/lib.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum IndexUnit {" }
  let derive_file_search_options () : derive_decl =
    { source = "file-search/src/lib.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub struct FileSearchOptions {" }
  let derive_run_reporter () : derive_decl =
    { source = "file-search/src/lib.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RunReporter {" }
  let all = [
    derive_file_match (); derive_match_type (); derive_file_search_results (); derive_file_search_snapshot ();
    derive_index_unit (); derive_file_search_options (); derive_run_reporter ();
  ]
end

module FileSearchSrcLibTests = struct
  let derive_recording_reporter () : derive_decl =
    { source = "file-search/src/lib_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(super) struct RecordingReporter {" }
  let all = [
    derive_recording_reporter ();
  ]
end

module FileSearchSrcSnapshot = struct
  let derive_ranking () : derive_decl =
    { source = "file-search/src/snapshot.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(super) struct Ranking {" }
  let all = [
    derive_ranking ();
  ]
end

module FileWatcherSrcLib = struct
  let derive_file_watcher_event () : derive_decl =
    { source = "file-watcher/src/lib.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct FileWatcherEvent {" }
  let derive_watch_path () : derive_decl =
    { source = "file-watcher/src/lib.rs";
      header = "#[derive(Clone, Debug, Eq, Hash, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "Hash"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct WatchPath {" }
  let derive_watch_state () : derive_decl =
    { source = "file-watcher/src/lib.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct WatchState {" }
  let derive_subscriber_watch_key () : derive_decl =
    { source = "file-watcher/src/lib.rs";
      header = "#[derive(Clone, Debug, Eq, Hash, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "Hash"; "PartialEq"]; owner_kind = "struct";
      owner = "struct SubscriberWatchKey {" }
  let derive_subscriber_watch_registration () : derive_decl =
    { source = "file-watcher/src/lib.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct SubscriberWatchRegistration {" }
  let derive_path_watch_counts () : derive_decl =
    { source = "file-watcher/src/lib.rs";
      header = "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "struct PathWatchCounts {" }
  let all = [
    derive_file_watcher_event (); derive_watch_path (); derive_watch_state (); derive_subscriber_watch_key ();
    derive_subscriber_watch_registration (); derive_path_watch_counts ();
  ]
end

module ShellCommandSrcShellDetect = struct
  let derive_shell_type () : derive_decl =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[derive(Debug, PartialEq, Eq, Clone, Copy, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Eq"; "Clone"; "Copy"; "Serialize"; "Deserialize"]; owner_kind = "enum";
      owner = "pub enum ShellType {" }
  let derive_detected_shell () : derive_decl =
    { source = "shell-command/src/shell_detect.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct DetectedShell {" }
  let all = [
    derive_shell_type (); derive_detected_shell ();
  ]
end

module ShellCommandSrcShellSnapshot = struct
  let derive_snapshot_startup () : derive_decl =
    { source = "shell-command/src/shell_snapshot.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "pub enum SnapshotStartup {" }
  let all = [
    derive_snapshot_startup ();
  ]
end

module ShellCommandSrcShellSnapshotCapture = struct
  let derive_snapshot_capture_options () : derive_decl =
    { source = "shell-command/src/shell_snapshot_capture.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "struct";
      owner = "pub struct SnapshotCaptureOptions {" }
  let all = [
    derive_snapshot_capture_options ();
  ]
end

module ShellCommandSrcShellSnapshotLiterals = struct
  let derive_quoting () : derive_decl =
    { source = "shell-command/src/shell_snapshot_literals.rs";
      header = "#[derive(Clone, Copy, Eq, Hash, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Eq"; "Hash"; "PartialEq"]; owner_kind = "enum";
      owner = "pub(super) enum Quoting {" }
  let derive_parsing () : derive_decl =
    { source = "shell-command/src/shell_snapshot_literals.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum Parsing {" }
  let derive_zsh_byte_modifiers () : derive_decl =
    { source = "shell-command/src/shell_snapshot_literals.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct ZshByteModifiers {" }
  let all = [
    derive_quoting (); derive_parsing (); derive_zsh_byte_modifiers ();
  ]
end

module ShellCommandSrcShellSnapshotRender = struct
  let derive_value () : derive_decl =
    { source = "shell-command/src/shell_snapshot_render.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(super) struct Value {" }
  let all = [
    derive_value ();
  ]
end

module ShellCommandSrcCommandSafetyIsDangerousCommand = struct
  let derive_dangerous_command_platform () : derive_decl =
    { source = "shell-command/src/command_safety/is_dangerous_command.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum DangerousCommandPlatform {" }
  let derive_dangerous_command_match () : derive_decl =
    { source = "shell-command/src/command_safety/is_dangerous_command.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum DangerousCommandMatch {" }
  let all = [
    derive_dangerous_command_platform (); derive_dangerous_command_match ();
  ]
end

module ShellCommandSrcCommandSafetyPowershellParser = struct
  let derive_powershell_parse_outcome () : derive_decl =
    { source = "shell-command/src/command_safety/powershell_parser.rs";
      header = "#[derive(Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(super) enum PowershellParseOutcome {" }
  let derive_powershell_parser_request () : derive_decl =
    { source = "shell-command/src/command_safety/powershell_parser.rs";
      header = "#[derive(Serialize)]"; condition = "";
      traits = ["Serialize"]; owner_kind = "struct";
      owner = "struct PowershellParserRequest {" }
  let derive_powershell_parser_response () : derive_decl =
    { source = "shell-command/src/command_safety/powershell_parser.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct PowershellParserResponse {" }
  let all = [
    derive_powershell_parse_outcome (); derive_powershell_parser_request (); derive_powershell_parser_response ();
  ]
end

module ShellCommandSrcCommandSafetyPowershellTreeSitterTests = struct
  let derive_fixture_case () : derive_decl =
    { source = "shell-command/src/command_safety/powershell_tree_sitter_tests.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct FixtureCase {" }
  let all = [
    derive_fixture_case ();
  ]
end

module ExecpolicySrcAmend = struct
  let derive_amend_error () : derive_decl =
    { source = "execpolicy/src/amend.rs";
      header = "#[derive(Debug, Error)]"; condition = "";
      traits = ["Debug"; "Error"]; owner_kind = "enum";
      owner = "pub enum AmendError {" }
  let all = [
    derive_amend_error ();
  ]
end

module ExecpolicySrcError = struct
  let derive_error () : derive_decl =
    { source = "execpolicy/src/error.rs";
      header = "#[derive(Debug, Error)]"; condition = "";
      traits = ["Debug"; "Error"]; owner_kind = "enum";
      owner = "pub enum Error {" }
  let all = [
    derive_error ();
  ]
end

module ExecpolicySrcExecpolicycheck = struct
  let derive_exec_policy_check_command () : derive_decl =
    { source = "execpolicy/src/execpolicycheck.rs";
      header = "#[derive(Debug, Parser, Clone)]"; condition = "";
      traits = ["Debug"; "Parser"; "Clone"]; owner_kind = "struct";
      owner = "pub struct ExecPolicyCheckCommand {" }
  let derive_exec_policy_check_output () : derive_decl =
    { source = "execpolicy/src/execpolicycheck.rs";
      header = "#[derive(Serialize)]"; condition = "";
      traits = ["Serialize"]; owner_kind = "struct";
      owner = "struct ExecPolicyCheckOutput<'a> {" }
  let all = [
    derive_exec_policy_check_command (); derive_exec_policy_check_output ();
  ]
end

module ExecpolicySrcMain = struct
  let derive_cli () : derive_decl =
    { source = "execpolicy/src/main.rs";
      header = "#[derive(Parser)]"; condition = "";
      traits = ["Parser"]; owner_kind = "enum";
      owner = "enum Cli {" }
  let all = [
    derive_cli ();
  ]
end

module ExecpolicySrcParser = struct
  let derive_policy_builder () : derive_decl =
    { source = "execpolicy/src/parser.rs";
      header = "#[derive(Debug, ProvidesStaticType)]"; condition = "";
      traits = ["Debug"; "ProvidesStaticType"]; owner_kind = "struct";
      owner = "struct PolicyBuilder {" }
  let derive_pending_example_validation () : derive_decl =
    { source = "execpolicy/src/parser.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "struct PendingExampleValidation {" }
  let all = [
    derive_policy_builder (); derive_pending_example_validation ();
  ]
end

module ExecpolicyTestsBasic = struct
  let derive_rule_snapshot () : derive_decl =
    { source = "execpolicy/tests/basic.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "enum RuleSnapshot {" }
  let all = [
    derive_rule_snapshot ();
  ]
end

module GitUtilsSrcApply = struct
  let derive_apply_git_request () : derive_decl =
    { source = "git-utils/src/apply.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub struct ApplyGitRequest {" }
  let derive_apply_git_result () : derive_decl =
    { source = "git-utils/src/apply.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub struct ApplyGitResult {" }
  let all = [
    derive_apply_git_request (); derive_apply_git_result ();
  ]
end

module GitUtilsSrcBaseline = struct
  let derive_git_baseline_change_status () : derive_decl =
    { source = "git-utils/src/baseline.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum GitBaselineChangeStatus {" }
  let derive_git_baseline_change () : derive_decl =
    { source = "git-utils/src/baseline.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct GitBaselineChange {" }
  let derive_git_baseline_diff () : derive_decl =
    { source = "git-utils/src/baseline.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct GitBaselineDiff {" }
  let derive_git_baseline_file_entry () : derive_decl =
    { source = "git-utils/src/baseline.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "struct GitBaselineFileEntry {" }
  let all = [
    derive_git_baseline_change_status (); derive_git_baseline_change (); derive_git_baseline_diff (); derive_git_baseline_file_entry ();
  ]
end

module GitUtilsSrcErrors = struct
  let derive_git_tooling_error () : derive_decl =
    { source = "git-utils/src/errors.rs";
      header = "#[derive(Debug, Error)]"; condition = "";
      traits = ["Debug"; "Error"]; owner_kind = "enum";
      owner = "pub enum GitToolingError {" }
  let all = [
    derive_git_tooling_error ();
  ]
end

module GitUtilsSrcFsmonitor = struct
  let derive_fsmonitor_override () : derive_decl =
    { source = "git-utils/src/fsmonitor.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum FsmonitorOverride {" }
  let all = [
    derive_fsmonitor_override ();
  ]
end

module GitUtilsSrcGitProcessTests = struct
  let derive_git_wrapper_lifetime () : derive_decl =
    { source = "git-utils/src/git_process_tests.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum GitWrapperLifetime {" }
  let all = [
    derive_git_wrapper_lifetime ();
  ]
end

module GitUtilsSrcInfo = struct
  let derive_git_info () : derive_decl =
    { source = "git-utils/src/info.rs";
      header = "#[derive(Serialize, Deserialize, Clone, Debug, JsonSchema, TS)]"; condition = "";
      traits = ["Serialize"; "Deserialize"; "Clone"; "Debug"; "JsonSchema"; "TS"]; owner_kind = "struct";
      owner = "pub struct GitInfo {" }
  let derive_git_diff_to_remote () : derive_decl =
    { source = "git-utils/src/info.rs";
      header = "#[derive(Serialize, Deserialize, Clone, Debug)]"; condition = "";
      traits = ["Serialize"; "Deserialize"; "Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub struct GitDiffToRemote {" }
  let derive_git_head_state () : derive_decl =
    { source = "git-utils/src/info.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum GitHeadState {" }
  let derive_commit_log_entry () : derive_decl =
    { source = "git-utils/src/info.rs";
      header = "#[derive(Clone, Debug, Serialize, Deserialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Serialize"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct CommitLogEntry {" }
  let all = [
    derive_git_info (); derive_git_diff_to_remote (); derive_git_head_state (); derive_commit_log_entry ();
  ]
end

module GitUtilsSrcStatus = struct
  let derive_git_worktree_status () : derive_decl =
    { source = "git-utils/src/status.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct GitWorktreeStatus {" }
  let all = [
    derive_git_worktree_status ();
  ]
end

module GitUtilsSrcTrust = struct
  let derive_trust_path () : derive_decl =
    { source = "git-utils/src/trust.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "enum";
      owner = "enum TrustPath {" }
  let all = [
    derive_trust_path ();
  ]
end

module GitUtilsSrcWorktree = struct
  let derive_repository_identity () : derive_decl =
    { source = "git-utils/src/worktree.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq, Hash)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"; "Hash"]; owner_kind = "struct";
      owner = "pub struct RepositoryIdentity {" }
  let all = [
    derive_repository_identity ();
  ]
end

module ExtGoalSrcAccounting = struct
  let derive_goal_accounting_state () : derive_decl =
    { source = "ext/goal/src/accounting.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct GoalAccountingState {" }
  let derive_goal_accounting_inner () : derive_decl =
    { source = "ext/goal/src/accounting.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "struct GoalAccountingInner {" }
  let derive_goal_turn_accounting () : derive_decl =
    { source = "ext/goal/src/accounting.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "struct GoalTurnAccounting {" }
  let derive_goal_wall_clock_accounting () : derive_decl =
    { source = "ext/goal/src/accounting.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "struct";
      owner = "struct GoalWallClockAccounting {" }
  let derive_goal_progress_snapshot () : derive_decl =
    { source = "ext/goal/src/accounting.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct GoalProgressSnapshot {" }
  let derive_idle_goal_progress_snapshot () : derive_decl =
    { source = "ext/goal/src/accounting.rs";
      header = "#[derive(Debug, Clone)]"; condition = "";
      traits = ["Debug"; "Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct IdleGoalProgressSnapshot {" }
  let derive_budget_limited_goal_disposition () : derive_decl =
    { source = "ext/goal/src/accounting.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(crate) enum BudgetLimitedGoalDisposition {" }
  let derive_recorded_token_delta () : derive_decl =
    { source = "ext/goal/src/accounting.rs";
      header = "#[derive(Debug, Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub(crate) struct RecordedTokenDelta {" }
  let all = [
    derive_goal_accounting_state (); derive_goal_accounting_inner (); derive_goal_turn_accounting (); derive_goal_wall_clock_accounting ();
    derive_goal_progress_snapshot (); derive_idle_goal_progress_snapshot (); derive_budget_limited_goal_disposition (); derive_recorded_token_delta ();
  ]
end

module ExtGoalSrcAnalytics = struct
  let derive_goal_analytics () : derive_decl =
    { source = "ext/goal/src/analytics.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct GoalAnalytics {" }
  let all = [
    derive_goal_analytics ();
  ]
end

module ExtGoalSrcApi = struct
  let derive_goal_service_error () : derive_decl =
    { source = "ext/goal/src/api.rs";
      header = "#[derive(Debug, Clone, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Clone"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum GoalServiceError {" }
  let derive_goal_objective_update () : derive_decl =
    { source = "ext/goal/src/api.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum GoalObjectiveUpdate<'a> {" }
  let derive_goal_token_budget_update () : derive_decl =
    { source = "ext/goal/src/api.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum GoalTokenBudgetUpdate {" }
  let derive_goal_set_request () : derive_decl =
    { source = "ext/goal/src/api.rs";
      header = "#[derive(Clone, Copy, Debug)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"]; owner_kind = "struct";
      owner = "pub struct GoalSetRequest<'a> {" }
  let derive_goal_set_outcome () : derive_decl =
    { source = "ext/goal/src/api.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub struct GoalSetOutcome {" }
  let derive_goal_service () : derive_decl =
    { source = "ext/goal/src/api.rs";
      header = "#[derive(Debug, Default)]"; condition = "";
      traits = ["Debug"; "Default"]; owner_kind = "struct";
      owner = "pub struct GoalService {" }
  let all = [
    derive_goal_service_error (); derive_goal_objective_update (); derive_goal_token_budget_update (); derive_goal_set_request ();
    derive_goal_set_outcome (); derive_goal_service ();
  ]
end

module ExtGoalSrcEvents = struct
  let derive_goal_event_emitter () : derive_decl =
    { source = "ext/goal/src/events.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct GoalEventEmitter {" }
  let all = [
    derive_goal_event_emitter ();
  ]
end

module ExtGoalSrcExtension = struct
  let derive_goal_extension_config () : derive_decl =
    { source = "ext/goal/src/extension.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub struct GoalExtensionConfig {" }
  let derive_goal_extension () : derive_decl =
    { source = "ext/goal/src/extension.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct GoalExtension<C> {" }
  let all = [
    derive_goal_extension_config (); derive_goal_extension ();
  ]
end

module ExtGoalSrcMetrics = struct
  let derive_tool_metadata () : derive_decl =
    { source = "ext/goal/src/metrics.rs";
      header = "#[derive(Deserialize)]"; condition = "";
      traits = ["Deserialize"]; owner_kind = "struct";
      owner = "struct ToolMetadata {" }
  let derive_goal_metrics () : derive_decl =
    { source = "ext/goal/src/metrics.rs";
      header = "#[derive(Clone, Default)]"; condition = "";
      traits = ["Clone"; "Default"]; owner_kind = "struct";
      owner = "pub(crate) struct GoalMetrics {" }
  let all = [
    derive_tool_metadata (); derive_goal_metrics ();
  ]
end

module ExtGoalSrcRuntime = struct
  let derive_goal_runtime_handle () : derive_decl =
    { source = "ext/goal/src/runtime.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct GoalRuntimeHandle {" }
  let derive_previous_goal_snapshot () : derive_decl =
    { source = "ext/goal/src/runtime.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct PreviousGoalSnapshot {" }
  let all = [
    derive_goal_runtime_handle (); derive_previous_goal_snapshot ();
  ]
end

module ExtGoalSrcTool = struct
  let derive_goal_tool_executor () : derive_decl =
    { source = "ext/goal/src/tool.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct GoalToolExecutor {" }
  let derive_goal_tool_kind () : derive_decl =
    { source = "ext/goal/src/tool.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "enum";
      owner = "enum GoalToolKind {" }
  let derive_create_goal_request () : derive_decl =
    { source = "ext/goal/src/tool.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "pub struct CreateGoalRequest {" }
  let derive_update_goal_args () : derive_decl =
    { source = "ext/goal/src/tool.rs";
      header = "#[derive(Debug, Deserialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"]; owner_kind = "struct";
      owner = "struct UpdateGoalArgs {" }
  let derive_goal_tool_response () : derive_decl =
    { source = "ext/goal/src/tool.rs";
      header = "#[derive(Debug, PartialEq, Serialize)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Serialize"]; owner_kind = "struct";
      owner = "struct GoalToolResponse {" }
  let derive_completion_budget_report () : derive_decl =
    { source = "ext/goal/src/tool.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "enum CompletionBudgetReport {" }
  let all = [
    derive_goal_tool_executor (); derive_goal_tool_kind (); derive_create_goal_request (); derive_update_goal_args ();
    derive_goal_tool_response (); derive_completion_budget_report ();
  ]
end

module ExtGoalTestsGoalExtensionBackend = struct
  let derive_recording_event_sink () : derive_decl =
    { source = "ext/goal/tests/goal_extension_backend.rs";
      header = "#[derive(Debug, Default)]"; condition = "";
      traits = ["Debug"; "Default"]; owner_kind = "struct";
      owner = "struct RecordingEventSink {" }
  let derive_captured_goal_event () : derive_decl =
    { source = "ext/goal/tests/goal_extension_backend.rs";
      header = "#[derive(Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "struct CapturedGoalEvent {" }
  let all = [
    derive_recording_event_sink (); derive_captured_goal_event ();
  ]
end

let all_decls =
  ToolsSrcCodeMode.all @ ToolsSrcFunctionCallError.all @ ToolsSrcFunctionsNamespaceFunctionPrefixes.all @ ToolsSrcIndirectNamespacePrefixes.all @ ToolsSrcJsonSchema.all @ ToolsSrcOutputSchema.all @ ToolsSrcRequestPluginInstall.all @ ToolsSrcResponsesApi.all @ ToolsSrcToolCall.all @ ToolsSrcToolConfig.all @ ToolsSrcToolDefinition.all @ ToolsSrcToolDiscovery.all @ ToolsSrcToolExecutor.all @ ToolsSrcToolOutput.all @ ToolsSrcToolPayload.all @ ToolsSrcToolSearch.all @ ToolsSrcToolSpec.all @ ToolsSrcJsonSchemaTraversal.all @ ToolsSrcJsonSchemaTypes.all @ ToolsTestsJsonSchemaPolicyFixtures.all @ ApplyPatchSrcFileUpdate.all @ ApplyPatchSrcInvocation.all @ ApplyPatchSrcLib.all @ ApplyPatchSrcParser.all @ ApplyPatchSrcStreamingParser.all @ ApplyPatchSrcTextFile.all @ ApplyPatchTestsSuiteScenarios.all @ FileSystemSrcEnvironmentAccessor.all @ FileSystemSrcFindUp.all @ FileSystemSrcLib.all @ FileSystemSrcLocalLogs.all @ FileSearchSrcCli.all @ FileSearchSrcLib.all @ FileSearchSrcLibTests.all @ FileSearchSrcSnapshot.all @ FileWatcherSrcLib.all @ ShellCommandSrcShellDetect.all @ ShellCommandSrcShellSnapshot.all @ ShellCommandSrcShellSnapshotCapture.all @ ShellCommandSrcShellSnapshotLiterals.all @ ShellCommandSrcShellSnapshotRender.all @ ShellCommandSrcCommandSafetyIsDangerousCommand.all @ ShellCommandSrcCommandSafetyPowershellParser.all @ ShellCommandSrcCommandSafetyPowershellTreeSitterTests.all @ ExecpolicySrcAmend.all @ ExecpolicySrcError.all @ ExecpolicySrcExecpolicycheck.all @ ExecpolicySrcMain.all @ ExecpolicySrcParser.all @ ExecpolicyTestsBasic.all @ GitUtilsSrcApply.all @ GitUtilsSrcBaseline.all @ GitUtilsSrcErrors.all @ GitUtilsSrcFsmonitor.all @ GitUtilsSrcGitProcessTests.all @ GitUtilsSrcInfo.all @ GitUtilsSrcStatus.all @ GitUtilsSrcTrust.all @ GitUtilsSrcWorktree.all @ ExtGoalSrcAccounting.all @ ExtGoalSrcAnalytics.all @ ExtGoalSrcApi.all @ ExtGoalSrcEvents.all @ ExtGoalSrcExtension.all @ ExtGoalSrcMetrics.all @ ExtGoalSrcRuntime.all @ ExtGoalSrcTool.all @ ExtGoalTestsGoalExtensionBackend.all
let total_traits = total_traits_of all_decls
