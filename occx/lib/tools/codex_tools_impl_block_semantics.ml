(* Completeness deepening round 19 (2026-12-25, tools
   line): remaining named surface is 0 and the fn and
   non-fn item layers are closed, so this round opens
   the impl-block layer.  Masked census over the 18
   owning crates (upstream 52baeae; registry/selftest/
   named-surface text excluded) finds 1,045 line-start
   impl tokens: 2 are impl-Trait return types, leaving
   1,043 impl blocks (525 trait, 518 inherent, 10 with
   where clauses, 6 cfg-gated, 35 empty marker/default
   impls, one macro_rules template pair), every header
   absent verbatim from occx/lib/tools body text.  This
   module bodies the tools, apply-patch, file-system, file-search, file-watcher,
   exec-server-protocol, code-mode, code-mode-host,
   code-mode-protocol, code-mode-runtime, shell-command,
   execpolicy, git-utils and ext/goal share (317 occurrences)
   semantic 1:1: each impl is a real binding returning
   its source, kind, trait, self type, where clause,
   attributes, declaration header verbatim (whitespace
   outside string literals collapsed) and ordered
   direct members with visibility/qualifiers (2,989 fn,
   20 associated type, 3 associated const across all
   modules; member bodies were bodied in earlier fn
   rounds).  Host effects stay with the caller via
   [run]'s check callback.  ococ overlap: ococ has no
   impl-block surface; registered only, no
   replacement. *)

type impl_kind = Trait | Inherent
type impl_block = {
  source : string; kind : impl_kind; trait_name : string;
  self_type : string; where_clause : string;
  attributes : string list; header : string;
  members : string list; }
let bodied_occurrences = 317
let run ~check block = check block
let count_kind kind blocks =
  List.length (List.filter (fun b -> b.kind = kind) blocks)
let trait_impls blocks =
  List.filter (fun b -> b.kind = Trait) blocks
let inherent_impls blocks =
  List.filter (fun b -> b.kind = Inherent) blocks
let find_self self_type blocks =
  List.filter (fun b -> b.self_type = self_type) blocks
let find_trait trait_name blocks =
  List.filter (fun b -> b.trait_name = trait_name) blocks
let has_member block member = List.mem member block.members
let is_empty block = block.members = []
let total_members_of blocks =
  List.fold_left (fun acc b -> acc + List.length b.members) 0 blocks


module ToolsSrcCodeMode = struct
  let impl_code_mode_schema_options () : impl_block =
    { source = "tools/src/code_mode.rs"; kind = Inherent; trait_name = ""; self_type = "CodeModeSchemaOptions"; where_clause = "";
      attributes = []; header = "impl CodeModeSchemaOptions"; members = ["fn input_schema"] }
  let all = [
    impl_code_mode_schema_options ();
  ]
end

module ToolsSrcFunctionsNamespaceFunctionPrefixes = struct
  let impl_functions_namespace_function_prefixes () : impl_block =
    { source = "tools/src/functions_namespace_function_prefixes.rs"; kind = Inherent; trait_name = ""; self_type = "FunctionsNamespaceFunctionPrefixes"; where_clause = "";
      attributes = []; header = "impl FunctionsNamespaceFunctionPrefixes"; members = ["pub fn new"; "pub fn prepare"; "fn prepend"] }
  let all = [
    impl_functions_namespace_function_prefixes ();
  ]
end

module ToolsSrcIndirectNamespacePrefixes = struct
  let impl_indirect_namespace_prefixes () : impl_block =
    { source = "tools/src/indirect_namespace_prefixes.rs"; kind = Inherent; trait_name = ""; self_type = "IndirectNamespacePrefixes<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> IndirectNamespacePrefixes<'a>";
      members = [
        "pub fn new"; "pub fn is_empty"; "pub fn apply_code_mode"; "pub fn apply_code_mode_description"; "pub fn apply_exec_prompt"; "pub fn apply_search"; "fn flat_prefix";
        "fn prefix";
      ] }
  let all = [
    impl_indirect_namespace_prefixes ();
  ]
end

module ToolsSrcOutputSchema = struct
  let impl_tool_output_schema () : impl_block =
    { source = "tools/src/output_schema.rs"; kind = Inherent; trait_name = ""; self_type = "ToolOutputSchema"; where_clause = "";
      attributes = []; header = "impl ToolOutputSchema"; members = ["pub(crate) fn from_mcp_output_schema"; "pub fn to_value"; "pub fn into_value"] }
  let from_for_tool_output_schema () : impl_block =
    { source = "tools/src/output_schema.rs"; kind = Trait; trait_name = "From<Value>"; self_type = "ToolOutputSchema"; where_clause = "";
      attributes = []; header = "impl From<Value> for ToolOutputSchema"; members = ["fn from"] }
  let partial_eq_for_tool_output_schema () : impl_block =
    { source = "tools/src/output_schema.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "ToolOutputSchema"; where_clause = "";
      attributes = []; header = "impl PartialEq for ToolOutputSchema"; members = ["fn eq"] }
  let all = [
    impl_tool_output_schema (); from_for_tool_output_schema (); partial_eq_for_tool_output_schema ();
  ]
end

module ToolsSrcToolCall = struct
  let impl_conversation_history () : impl_block =
    { source = "tools/src/tool_call.rs"; kind = Inherent; trait_name = ""; self_type = "ConversationHistory"; where_clause = "";
      attributes = []; header = "impl ConversationHistory"; members = ["pub fn new"; "pub fn new_deferred"; "pub fn items"] }
  let default_for_conversation_history () : impl_block =
    { source = "tools/src/tool_call.rs"; kind = Trait; trait_name = "Default"; self_type = "ConversationHistory"; where_clause = "";
      attributes = []; header = "impl Default for ConversationHistory"; members = ["fn default"] }
  let debug_for_conversation_history () : impl_block =
    { source = "tools/src/tool_call.rs"; kind = Trait; trait_name = "fmt::Debug"; self_type = "ConversationHistory"; where_clause = "";
      attributes = []; header = "impl fmt::Debug for ConversationHistory"; members = ["fn fmt"] }
  let impl_tool_environment () : impl_block =
    { source = "tools/src/tool_call.rs"; kind = Inherent; trait_name = ""; self_type = "ToolEnvironment<'call>"; where_clause = "";
      attributes = []; header = "impl<'call> ToolEnvironment<'call>"; members = ["pub fn new"; "pub fn fs"; "pub fn resolve_absolute_path"] }
  let turn_item_emitter_for_noop_turn_item_emitter () : impl_block =
    { source = "tools/src/tool_call.rs"; kind = Trait; trait_name = "TurnItemEmitter"; self_type = "NoopTurnItemEmitter"; where_clause = "";
      attributes = []; header = "impl TurnItemEmitter for NoopTurnItemEmitter"; members = ["fn emit_started"; "fn emit_completed"] }
  let debug_for_tool_call () : impl_block =
    { source = "tools/src/tool_call.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "ToolCall<'_>"; where_clause = "";
      attributes = []; header = "impl std::fmt::Debug for ToolCall<'_>"; members = ["fn fmt"] }
  let impl_tool_call () : impl_block =
    { source = "tools/src/tool_call.rs"; kind = Inherent; trait_name = ""; self_type = "ToolCall<'_>"; where_clause = "";
      attributes = []; header = "impl ToolCall<'_>"; members = ["pub fn response_byte_budget"; "pub fn function_arguments"] }
  let all = [
    impl_conversation_history (); default_for_conversation_history (); debug_for_conversation_history (); impl_tool_environment ();
    turn_item_emitter_for_noop_turn_item_emitter (); debug_for_tool_call (); impl_tool_call ();
  ]
end

module ToolsSrcToolConfig = struct
  let impl_tool_environment_mode () : impl_block =
    { source = "tools/src/tool_config.rs"; kind = Inherent; trait_name = ""; self_type = "ToolEnvironmentMode"; where_clause = "";
      attributes = []; header = "impl ToolEnvironmentMode"; members = ["pub fn from_count"; "pub fn has_environment"] }
  let all = [
    impl_tool_environment_mode ();
  ]
end

module ToolsSrcToolDefinition = struct
  let impl_tool_definition () : impl_block =
    { source = "tools/src/tool_definition.rs"; kind = Inherent; trait_name = ""; self_type = "ToolDefinition"; where_clause = "";
      attributes = []; header = "impl ToolDefinition"; members = ["pub fn renamed"; "pub fn into_deferred"] }
  let all = [
    impl_tool_definition ();
  ]
end

module ToolsSrcToolDiscovery = struct
  let impl_discoverable_tool () : impl_block =
    { source = "tools/src/tool_discovery.rs"; kind = Inherent; trait_name = ""; self_type = "DiscoverableTool"; where_clause = "";
      attributes = []; header = "impl DiscoverableTool"; members = ["pub fn tool_type"; "pub fn id"; "pub fn name"; "pub fn install_url"] }
  let from_for_discoverable_tool () : impl_block =
    { source = "tools/src/tool_discovery.rs"; kind = Trait; trait_name = "From<DiscoverableConnectorInfo>"; self_type = "DiscoverableTool"; where_clause = "";
      attributes = []; header = "impl From<DiscoverableConnectorInfo> for DiscoverableTool"; members = ["fn from"] }
  let from_for_discoverable_tool_2 () : impl_block =
    { source = "tools/src/tool_discovery.rs"; kind = Trait; trait_name = "From<DiscoverablePluginInfo>"; self_type = "DiscoverableTool"; where_clause = "";
      attributes = []; header = "impl From<DiscoverablePluginInfo> for DiscoverableTool"; members = ["fn from"] }
  let all = [
    impl_discoverable_tool (); from_for_discoverable_tool (); from_for_discoverable_tool_2 ();
  ]
end

module ToolsSrcToolExecutor = struct
  let from_for_tool_exposures () : impl_block =
    { source = "tools/src/tool_executor.rs"; kind = Trait; trait_name = "From<ToolExposureSurface>"; self_type = "ToolExposures"; where_clause = "";
      attributes = []; header = "impl From<ToolExposureSurface> for ToolExposures"; members = ["fn from"] }
  let from_iterator_for_tool_exposures () : impl_block =
    { source = "tools/src/tool_executor.rs"; kind = Trait; trait_name = "FromIterator<ToolExposureSurface>"; self_type = "ToolExposures"; where_clause = "";
      attributes = []; header = "impl FromIterator<ToolExposureSurface> for ToolExposures"; members = ["fn from_iter"] }
  let impl_tool_exposure () : impl_block =
    { source = "tools/src/tool_executor.rs"; kind = Inherent; trait_name = ""; self_type = "ToolExposure"; where_clause = "";
      attributes = []; header = "impl ToolExposure"; members = ["pub fn is_direct"; "pub fn is_deferred"; "pub fn is_available_in_code_mode"] }
  let tool_input_for_borrowed_tool_call () : impl_block =
    { source = "tools/src/tool_executor.rs"; kind = Trait; trait_name = "ToolInput"; self_type = "BorrowedToolCall"; where_clause = "";
      attributes = []; header = "impl ToolInput for BorrowedToolCall"; members = ["type Call"] }
  let all = [
    from_for_tool_exposures (); from_iterator_for_tool_exposures (); impl_tool_exposure (); tool_input_for_borrowed_tool_call ();
  ]
end

module ToolsSrcToolOutput = struct
  let tool_output_for_box () : impl_block =
    { source = "tools/src/tool_output.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "Box<T>"; where_clause = "where T: ToolOutput + ?Sized,";
      attributes = []; header = "impl<T> ToolOutput for Box<T> where T: ToolOutput + ?Sized,";
      members = [
        "fn log_output"; "fn success_for_logging"; "fn was_aborted"; "fn set_handler_duration_ms"; "fn contains_external_context"; "fn output_budget_applied";
        "fn fallback_token_limit_override"; "fn to_response_item"; "fn post_tool_use_id"; "fn committed_tool_name"; "fn post_tool_use_cwd"; "fn post_tool_use_input";
        "fn mcp_result"; "fn post_tool_use_response"; "fn code_mode_result"; "fn into_code_mode_result"; "fn tool_result_metadata";
      ] }
  let impl_json_tool_output () : impl_block =
    { source = "tools/src/tool_output.rs"; kind = Inherent; trait_name = ""; self_type = "JsonToolOutput"; where_clause = "";
      attributes = []; header = "impl JsonToolOutput"; members = ["pub fn new"; "pub fn with_success"; "pub fn with_external_context"] }
  let tool_output_for_json_tool_output () : impl_block =
    { source = "tools/src/tool_output.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "JsonToolOutput"; where_clause = "";
      attributes = []; header = "impl ToolOutput for JsonToolOutput"; members = ["fn log_output"; "fn success_for_logging"; "fn contains_external_context"; "fn to_response_item"; "fn post_tool_use_response"; "fn code_mode_result"] }
  let tool_output_for_call_tool_result () : impl_block =
    { source = "tools/src/tool_output.rs"; kind = Trait; trait_name = "ToolOutput"; self_type = "codex_protocol::mcp::CallToolResult"; where_clause = "";
      attributes = []; header = "impl ToolOutput for codex_protocol::mcp::CallToolResult"; members = ["fn log_output"; "fn success_for_logging"; "fn to_response_item"; "fn code_mode_result"] }
  let all = [
    tool_output_for_box (); impl_json_tool_output (); tool_output_for_json_tool_output (); tool_output_for_call_tool_result ();
  ]
end

module ToolsSrcToolPayload = struct
  let impl_tool_payload () : impl_block =
    { source = "tools/src/tool_payload.rs"; kind = Inherent; trait_name = ""; self_type = "ToolPayload"; where_clause = "";
      attributes = []; header = "impl ToolPayload"; members = ["pub fn log_payload"] }
  let all = [
    impl_tool_payload ();
  ]
end

module ToolsSrcToolSearch = struct
  let impl_tool_search_entry () : impl_block =
    { source = "tools/src/tool_search.rs"; kind = Inherent; trait_name = ""; self_type = "ToolSearchEntry"; where_clause = "";
      attributes = []; header = "impl ToolSearchEntry"; members = ["pub fn tool_names"; "pub fn to_loadable_spec"] }
  let impl_tool_search_info () : impl_block =
    { source = "tools/src/tool_search.rs"; kind = Inherent; trait_name = ""; self_type = "ToolSearchInfo"; where_clause = "";
      attributes = []; header = "impl ToolSearchInfo"; members = ["pub fn from_shared_spec"; "pub fn from_tool_spec"; "pub fn from_spec"] }
  let all = [
    impl_tool_search_entry (); impl_tool_search_info ();
  ]
end

module ToolsSrcToolSpec = struct
  let impl_tool_spec () : impl_block =
    { source = "tools/src/tool_spec.rs"; kind = Inherent; trait_name = ""; self_type = "ToolSpec"; where_clause = "";
      attributes = []; header = "impl ToolSpec"; members = ["pub fn name"] }
  let from_for_tool_spec () : impl_block =
    { source = "tools/src/tool_spec.rs"; kind = Trait; trait_name = "From<LoadableToolSpec>"; self_type = "ToolSpec"; where_clause = "";
      attributes = []; header = "impl From<LoadableToolSpec> for ToolSpec"; members = ["fn from"] }
  let from_for_responses_api_web_search_filters () : impl_block =
    { source = "tools/src/tool_spec.rs"; kind = Trait; trait_name = "From<ConfigWebSearchFilters>"; self_type = "ResponsesApiWebSearchFilters"; where_clause = "";
      attributes = []; header = "impl From<ConfigWebSearchFilters> for ResponsesApiWebSearchFilters"; members = ["fn from"] }
  let from_for_responses_api_web_search_user_location () : impl_block =
    { source = "tools/src/tool_spec.rs"; kind = Trait; trait_name = "From<ConfigWebSearchUserLocation>"; self_type = "ResponsesApiWebSearchUserLocation"; where_clause = "";
      attributes = []; header = "impl From<ConfigWebSearchUserLocation> for ResponsesApiWebSearchUserLocation"; members = ["fn from"] }
  let all = [
    impl_tool_spec (); from_for_tool_spec (); from_for_responses_api_web_search_filters (); from_for_responses_api_web_search_user_location ();
  ]
end

module ToolsSrcJsonSchemaTypes = struct
  let impl_json_schema () : impl_block =
    { source = "tools/src/json_schema/types.rs"; kind = Inherent; trait_name = ""; self_type = "JsonSchema"; where_clause = "";
      attributes = []; header = "impl JsonSchema";
      members = [
        "fn typed"; "pub fn any_of"; "pub fn one_of"; "pub fn all_of"; "pub fn boolean"; "pub fn string"; "pub fn with_encrypted"; "pub fn number"; "pub fn integer";
        "pub fn null"; "pub fn string_enum"; "pub fn array"; "pub fn object";
      ] }
  let from_for_additional_properties () : impl_block =
    { source = "tools/src/json_schema/types.rs"; kind = Trait; trait_name = "From<bool>"; self_type = "AdditionalProperties"; where_clause = "";
      attributes = []; header = "impl From<bool> for AdditionalProperties"; members = ["fn from"] }
  let from_for_additional_properties_2 () : impl_block =
    { source = "tools/src/json_schema/types.rs"; kind = Trait; trait_name = "From<JsonSchema>"; self_type = "AdditionalProperties"; where_clause = "";
      attributes = []; header = "impl From<JsonSchema> for AdditionalProperties"; members = ["fn from"] }
  let all = [
    impl_json_schema (); from_for_additional_properties (); from_for_additional_properties_2 ();
  ]
end

module ApplyPatchSrcInvocation = struct
  let impl_apply_patch_args () : impl_block =
    { source = "apply-patch/src/invocation.rs"; kind = Inherent; trait_name = ""; self_type = "ApplyPatchArgs"; where_clause = "";
      attributes = []; header = "impl ApplyPatchArgs"; members = ["pub async fn check_patch_parents"] }
  let all = [
    impl_apply_patch_args ();
  ]
end

module ApplyPatchSrcLib = struct
  let default_for_apply_patch_options () : impl_block =
    { source = "apply-patch/src/lib.rs"; kind = Trait; trait_name = "Default"; self_type = "ApplyPatchOptions"; where_clause = "";
      attributes = []; header = "impl Default for ApplyPatchOptions"; members = ["fn default"] }
  let from_for_apply_patch_error () : impl_block =
    { source = "apply-patch/src/lib.rs"; kind = Trait; trait_name = "From<std::io::Error>"; self_type = "ApplyPatchError"; where_clause = "";
      attributes = []; header = "impl From<std::io::Error> for ApplyPatchError"; members = ["fn from"] }
  let from_for_apply_patch_error_2 () : impl_block =
    { source = "apply-patch/src/lib.rs"; kind = Trait; trait_name = "From<&std::io::Error>"; self_type = "ApplyPatchError"; where_clause = "";
      attributes = []; header = "impl From<&std::io::Error> for ApplyPatchError"; members = ["fn from"] }
  let partial_eq_for_io_error () : impl_block =
    { source = "apply-patch/src/lib.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "IoError"; where_clause = "";
      attributes = []; header = "impl PartialEq for IoError"; members = ["fn eq"] }
  let impl_apply_patch_action () : impl_block =
    { source = "apply-patch/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "ApplyPatchAction"; where_clause = "";
      attributes = []; header = "impl ApplyPatchAction"; members = ["pub fn is_empty"; "pub fn changes"; "pub fn new_add_for_test"] }
  let impl_applied_patch_delta () : impl_block =
    { source = "apply-patch/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "AppliedPatchDelta"; where_clause = "";
      attributes = []; header = "impl AppliedPatchDelta"; members = ["fn new"; "fn empty"; "pub fn changes"; "pub fn is_empty"; "pub fn is_exact"; "pub fn append"] }
  let default_for_applied_patch_delta () : impl_block =
    { source = "apply-patch/src/lib.rs"; kind = Trait; trait_name = "Default"; self_type = "AppliedPatchDelta"; where_clause = "";
      attributes = []; header = "impl Default for AppliedPatchDelta"; members = ["fn default"] }
  let impl_apply_patch_failure () : impl_block =
    { source = "apply-patch/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "ApplyPatchFailure"; where_clause = "";
      attributes = []; header = "impl ApplyPatchFailure"; members = ["fn new"; "fn without_delta"; "pub fn delta"; "pub fn into_parts"] }
  let all = [
    default_for_apply_patch_options (); from_for_apply_patch_error (); from_for_apply_patch_error_2 (); partial_eq_for_io_error ();
    impl_apply_patch_action (); impl_applied_patch_delta (); default_for_applied_patch_delta (); impl_apply_patch_failure ();
  ]
end

module ApplyPatchSrcParser = struct
  let impl_hunk () : impl_block =
    { source = "apply-patch/src/parser.rs"; kind = Inherent; trait_name = ""; self_type = "Hunk"; where_clause = "";
      attributes = []; header = "impl Hunk"; members = ["pub(crate) fn paths"; "pub fn resolve_path"; "pub fn path"] }
  let impl_update_file_chunk () : impl_block =
    { source = "apply-patch/src/parser.rs"; kind = Inherent; trait_name = ""; self_type = "UpdateFileChunk"; where_clause = "";
      attributes = []; header = "impl UpdateFileChunk"; members = ["pub(crate) fn push_context_line"] }
  let all = [
    impl_hunk (); impl_update_file_chunk ();
  ]
end

module ApplyPatchSrcStreamingParser = struct
  let impl_streaming_patch_parser () : impl_block =
    { source = "apply-patch/src/streaming_parser.rs"; kind = Inherent; trait_name = ""; self_type = "StreamingPatchParser"; where_clause = "";
      attributes = []; header = "impl StreamingPatchParser"; members = ["pub fn environment_id"; "fn ensure_update_hunk_is_not_empty"; "fn handle_hunk_headers_and_end_patch"; "pub fn push_delta"; "pub fn finish"; "fn process_line"] }
  let all = [
    impl_streaming_patch_parser ();
  ]
end

module ApplyPatchSrcTextFile = struct
  let impl_line_ending () : impl_block =
    { source = "apply-patch/src/text_file.rs"; kind = Inherent; trait_name = ""; self_type = "LineEnding"; where_clause = "";
      attributes = []; header = "impl LineEnding"; members = ["fn as_str"] }
  let impl_source_file () : impl_block =
    { source = "apply-patch/src/text_file.rs"; kind = Inherent; trait_name = ""; self_type = "SourceFile"; where_clause = "";
      attributes = []; header = "impl SourceFile"; members = ["pub(super) fn parse"; "pub(super) fn line_texts"; "pub(super) fn apply_replacements"; "pub(super) fn into_contents"] }
  let all = [
    impl_line_ending (); impl_source_file ();
  ]
end

module FileSystemSrcEnvironmentAccessor = struct
  let environment_access_ext_for_t () : impl_block =
    { source = "file-system/src/environment_accessor.rs"; kind = Trait; trait_name = "EnvironmentAccessExt"; self_type = "T"; where_clause = "";
      attributes = []; header = "impl<T: EnvironmentAccess + ?Sized> EnvironmentAccessExt for T"; members = ["fn read_file_text"] }
  let impl_environment_access_key () : impl_block =
    { source = "file-system/src/environment_accessor.rs"; kind = Inherent; trait_name = ""; self_type = "EnvironmentAccessKey"; where_clause = "";
      attributes = []; header = "impl EnvironmentAccessKey"; members = ["pub fn same_file_system"] }
  let debug_for_environment_access_key () : impl_block =
    { source = "file-system/src/environment_accessor.rs"; kind = Trait; trait_name = "fmt::Debug"; self_type = "EnvironmentAccessKey"; where_clause = "";
      attributes = []; header = "impl fmt::Debug for EnvironmentAccessKey"; members = ["fn fmt"] }
  let partial_eq_for_environment_access_key () : impl_block =
    { source = "file-system/src/environment_accessor.rs"; kind = Trait; trait_name = "PartialEq"; self_type = "EnvironmentAccessKey"; where_clause = "";
      attributes = []; header = "impl PartialEq for EnvironmentAccessKey"; members = ["fn eq"] }
  let eq_for_environment_access_key () : impl_block =
    { source = "file-system/src/environment_accessor.rs"; kind = Trait; trait_name = "Eq"; self_type = "EnvironmentAccessKey"; where_clause = "";
      attributes = []; header = "impl Eq for EnvironmentAccessKey"; members = [] }
  let hash_for_environment_access_key () : impl_block =
    { source = "file-system/src/environment_accessor.rs"; kind = Trait; trait_name = "Hash"; self_type = "EnvironmentAccessKey"; where_clause = "";
      attributes = []; header = "impl Hash for EnvironmentAccessKey"; members = ["fn hash"] }
  let impl_file_system_environment_accessor () : impl_block =
    { source = "file-system/src/environment_accessor.rs"; kind = Inherent; trait_name = ""; self_type = "FileSystemEnvironmentAccessor<'environment>"; where_clause = "";
      attributes = []; header = "impl<'environment> FileSystemEnvironmentAccessor<'environment>"; members = ["pub fn new"; "pub fn unrestricted"] }
  let environment_access_for_file_system_environment_accessor () : impl_block =
    { source = "file-system/src/environment_accessor.rs"; kind = Trait; trait_name = "EnvironmentAccess"; self_type = "FileSystemEnvironmentAccessor<'_>"; where_clause = "";
      attributes = []; header = "impl EnvironmentAccess for FileSystemEnvironmentAccessor<'_>";
      members = [
        "fn watch_missing"; "fn cache_key"; "fn canonicalize"; "fn read_file"; "fn read_file_stream"; "fn write_file_stream"; "fn write_file"; "fn create_directory";
        "fn get_metadata"; "fn get_metadata_batch"; "fn read_directory"; "fn walk"; "fn remove"; "fn copy";
      ] }
  let all = [
    environment_access_ext_for_t (); impl_environment_access_key (); debug_for_environment_access_key (); partial_eq_for_environment_access_key ();
    eq_for_environment_access_key (); hash_for_environment_access_key (); impl_file_system_environment_accessor (); environment_access_for_file_system_environment_accessor ();
  ]
end

module FileSystemSrcLib = struct
  let default_for_read_file_options () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "Default"; self_type = "ReadFileOptions"; where_clause = "";
      attributes = []; header = "impl Default for ReadFileOptions"; members = ["fn default"] }
  let default_for_write_file_options () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "Default"; self_type = "WriteFileOptions"; where_clause = "";
      attributes = []; header = "impl Default for WriteFileOptions"; members = ["fn default"] }
  let default_for_get_metadata_options () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "Default"; self_type = "GetMetadataOptions"; where_clause = "";
      attributes = []; header = "impl Default for GetMetadataOptions"; members = ["fn default"] }
  let from_for_exec_file_system_path () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "From<FileSystemPath>"; self_type = "ExecFileSystemPath"; where_clause = "";
      attributes = []; header = "impl From<FileSystemPath> for ExecFileSystemPath"; members = ["fn from"] }
  let from_for_file_system_path () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "From<ExecFileSystemPath>"; self_type = "FileSystemPath"; where_clause = "";
      attributes = []; header = "impl From<ExecFileSystemPath> for FileSystemPath"; members = ["fn from"] }
  let from_for_exec_file_system_sandbox_entry () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "From<FileSystemSandboxEntry>"; self_type = "ExecFileSystemSandboxEntry"; where_clause = "";
      attributes = []; header = "impl From<FileSystemSandboxEntry> for ExecFileSystemSandboxEntry"; members = ["fn from"] }
  let from_for_file_system_sandbox_entry () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "From<ExecFileSystemSandboxEntry>"; self_type = "FileSystemSandboxEntry"; where_clause = "";
      attributes = []; header = "impl From<ExecFileSystemSandboxEntry> for FileSystemSandboxEntry"; members = ["fn from"] }
  let from_for_exec_managed_file_system_permissions () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "From<ManagedFileSystemPermissions>"; self_type = "ExecManagedFileSystemPermissions"; where_clause = "";
      attributes = []; header = "impl From<ManagedFileSystemPermissions> for ExecManagedFileSystemPermissions"; members = ["fn from"] }
  let from_for_managed_file_system_permissions () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "From<ExecManagedFileSystemPermissions>"; self_type = "ManagedFileSystemPermissions"; where_clause = "";
      attributes = []; header = "impl From<ExecManagedFileSystemPermissions> for ManagedFileSystemPermissions"; members = ["fn from"] }
  let from_for_exec_permission_profile () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "From<PermissionProfile>"; self_type = "ExecPermissionProfile"; where_clause = "";
      attributes = []; header = "impl From<PermissionProfile> for ExecPermissionProfile"; members = ["fn from"] }
  let from_for_permission_profile () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "From<ExecPermissionProfile>"; self_type = "PermissionProfile"; where_clause = "";
      attributes = []; header = "impl From<ExecPermissionProfile> for PermissionProfile"; members = ["fn from"] }
  let from_for_windows_sandbox_selection () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "From<WindowsSandboxLevel>"; self_type = "WindowsSandboxSelection"; where_clause = "";
      attributes = []; header = "impl From<WindowsSandboxLevel> for WindowsSandboxSelection"; members = ["fn from"] }
  let impl_file_system_sandbox_context () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "FileSystemSandboxContext"; where_clause = "";
      attributes = []; header = "impl FileSystemSandboxContext";
      members = [
        "pub fn from_permission_profile"; "pub fn should_read_from_sandbox"; "pub fn should_write_into_sandbox"; "pub fn windows_sandbox_is_requested"; "pub fn validate_file_system_paths_for_current_host";
        "pub fn policy_context";
      ] }
  let from_for_wire_file_system_sandbox_context () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "From<FileSystemSandboxContext>"; self_type = "WireFileSystemSandboxContext"; where_clause = "";
      attributes = []; header = "impl From<FileSystemSandboxContext> for WireFileSystemSandboxContext"; members = ["fn from"] }
  let impl_wire_file_system_sandbox_context () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "WireFileSystemSandboxContext"; where_clause = "";
      attributes = []; header = "impl WireFileSystemSandboxContext"; members = ["pub fn cwd"; "pub fn requires_cwd"; "pub fn into_context"] }
  let impl_file_system_read_stream () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "FileSystemReadStream"; where_clause = "";
      attributes = []; header = "impl FileSystemReadStream"; members = ["pub fn new"] }
  let stream_for_file_system_read_stream () : impl_block =
    { source = "file-system/src/lib.rs"; kind = Trait; trait_name = "Stream"; self_type = "FileSystemReadStream"; where_clause = "";
      attributes = []; header = "impl Stream for FileSystemReadStream"; members = ["type Item"; "fn poll_next"] }
  let all = [
    default_for_read_file_options (); default_for_write_file_options (); default_for_get_metadata_options (); from_for_exec_file_system_path ();
    from_for_file_system_path (); from_for_exec_file_system_sandbox_entry (); from_for_file_system_sandbox_entry (); from_for_exec_managed_file_system_permissions ();
    from_for_managed_file_system_permissions (); from_for_exec_permission_profile (); from_for_permission_profile (); from_for_windows_sandbox_selection ();
    impl_file_system_sandbox_context (); from_for_wire_file_system_sandbox_context (); impl_wire_file_system_sandbox_context (); impl_file_system_read_stream ();
    stream_for_file_system_read_stream ();
  ]
end

module FileSystemSrcLocalLogs = struct
  let impl_local_logs_dir () : impl_block =
    { source = "file-system/src/local_logs.rs"; kind = Inherent; trait_name = ""; self_type = "LocalLogsDir"; where_clause = "";
      attributes = []; header = "impl LocalLogsDir"; members = ["pub fn new"; "pub async fn initialize"; "pub fn path"] }
  let all = [
    impl_local_logs_dir ();
  ]
end

module FileSearchSrcLib = struct
  let impl_file_match () : impl_block =
    { source = "file-search/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "FileMatch"; where_clause = "";
      attributes = []; header = "impl FileMatch"; members = ["pub fn full_path"] }
  let default_for_file_search_options () : impl_block =
    { source = "file-search/src/lib.rs"; kind = Trait; trait_name = "Default"; self_type = "FileSearchOptions"; where_clause = "";
      attributes = []; header = "impl Default for FileSearchOptions"; members = ["fn default"] }
  let impl_file_search_session () : impl_block =
    { source = "file-search/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "FileSearchSession"; where_clause = "";
      attributes = []; header = "impl FileSearchSession"; members = ["pub fn update_query"] }
  let drop_for_file_search_session () : impl_block =
    { source = "file-search/src/lib.rs"; kind = Trait; trait_name = "Drop"; self_type = "FileSearchSession"; where_clause = "";
      attributes = []; header = "impl Drop for FileSearchSession"; members = ["fn drop"] }
  let session_reporter_for_run_reporter () : impl_block =
    { source = "file-search/src/lib.rs"; kind = Trait; trait_name = "SessionReporter"; self_type = "RunReporter"; where_clause = "";
      attributes = []; header = "impl SessionReporter for RunReporter"; members = ["fn on_update"; "fn on_complete"] }
  let impl_run_reporter () : impl_block =
    { source = "file-search/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "RunReporter"; where_clause = "";
      attributes = []; header = "impl RunReporter"; members = ["fn wait_for_complete"] }
  let all = [
    impl_file_match (); default_for_file_search_options (); impl_file_search_session (); drop_for_file_search_session ();
    session_reporter_for_run_reporter (); impl_run_reporter ();
  ]
end

module FileSearchSrcLibTests = struct
  let impl_recording_reporter () : impl_block =
    { source = "file-search/src/lib_tests.rs"; kind = Inherent; trait_name = ""; self_type = "RecordingReporter"; where_clause = "";
      attributes = []; header = "impl RecordingReporter"; members = ["fn wait_until"; "fn wait_for_complete"; "fn clear"; "fn updates"; "fn wait_for_updates_at_least"; "fn snapshot"] }
  let session_reporter_for_recording_reporter () : impl_block =
    { source = "file-search/src/lib_tests.rs"; kind = Trait; trait_name = "SessionReporter"; self_type = "RecordingReporter"; where_clause = "";
      attributes = []; header = "impl SessionReporter for RecordingReporter"; members = ["fn on_update"; "fn on_complete"] }
  let all = [
    impl_recording_reporter (); session_reporter_for_recording_reporter ();
  ]
end

module FileSearchSrcMain = struct
  let reporter_for_stdio_reporter () : impl_block =
    { source = "file-search/src/main.rs"; kind = Trait; trait_name = "Reporter"; self_type = "StdioReporter"; where_clause = "";
      attributes = []; header = "impl Reporter for StdioReporter"; members = ["fn report_match"; "fn warn_matches_truncated"; "fn warn_no_search_pattern"] }
  let all = [
    reporter_for_stdio_reporter ();
  ]
end

module FileSearchSrcSnapshot = struct
  let impl_ranking () : impl_block =
    { source = "file-search/src/snapshot.rs"; kind = Inherent; trait_name = ""; self_type = "Ranking"; where_clause = "";
      attributes = []; header = "impl Ranking"; members = ["pub(super) fn start"; "pub(super) fn advance"] }
  let all = [
    impl_ranking ();
  ]
end

module FileWatcherSrcLib = struct
  let impl_subscriber_state () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "SubscriberState"; where_clause = "";
      attributes = []; header = "impl SubscriberState"; members = ["fn refresh_excluded_event_roots"] }
  let impl_receiver () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "Receiver"; where_clause = "";
      attributes = []; header = "impl Receiver"; members = ["pub async fn recv"] }
  let impl_watch_sender () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "WatchSender"; where_clause = "";
      attributes = []; header = "impl WatchSender"; members = ["async fn add_changed_paths"] }
  let clone_for_watch_sender () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Trait; trait_name = "Clone"; self_type = "WatchSender"; where_clause = "";
      attributes = []; header = "impl Clone for WatchSender"; members = ["fn clone"] }
  let drop_for_watch_sender () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Trait; trait_name = "Drop"; self_type = "WatchSender"; where_clause = "";
      attributes = []; header = "impl Drop for WatchSender"; members = ["fn drop"] }
  let impl_path_watch_counts () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "PathWatchCounts"; where_clause = "";
      attributes = []; header = "impl PathWatchCounts"; members = ["fn increment"; "fn decrement"; "fn effective_mode"; "fn is_empty"] }
  let impl_throttled_watch_receiver () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "ThrottledWatchReceiver"; where_clause = "";
      attributes = []; header = "impl ThrottledWatchReceiver"; members = ["pub fn new"; "pub async fn recv"] }
  let impl_debounced_watch_receiver () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "DebouncedWatchReceiver"; where_clause = "";
      attributes = []; header = "impl DebouncedWatchReceiver"; members = ["pub fn new"; "pub async fn recv"] }
  let impl_file_watcher_subscriber () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "FileWatcherSubscriber"; where_clause = "";
      attributes = []; header = "impl FileWatcherSubscriber"; members = ["pub fn register_paths"; "pub(crate) fn register_path"] }
  let drop_for_file_watcher_subscriber () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Trait; trait_name = "Drop"; self_type = "FileWatcherSubscriber"; where_clause = "";
      attributes = []; header = "impl Drop for FileWatcherSubscriber"; members = ["fn drop"] }
  let impl_watch_registration () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "WatchRegistration"; where_clause = "";
      attributes = []; header = "impl WatchRegistration"; members = ["pub fn registration_succeeded"] }
  let default_for_watch_registration () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Trait; trait_name = "Default"; self_type = "WatchRegistration"; where_clause = "";
      attributes = []; header = "impl Default for WatchRegistration"; members = ["fn default"] }
  let drop_for_watch_registration () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Trait; trait_name = "Drop"; self_type = "WatchRegistration"; where_clause = "";
      attributes = []; header = "impl Drop for WatchRegistration"; members = ["fn drop"] }
  let impl_file_watcher () : impl_block =
    { source = "file-watcher/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "FileWatcher"; where_clause = "";
      attributes = []; header = "impl FileWatcher";
      members = [
        "pub fn new"; "pub fn noop"; "pub fn add_subscriber"; "pub fn add_subscriber_excluding"; "fn register_paths"; "fn unregister_paths"; "fn remove_subscriber";
        "fn reconfigure_watch"; "fn reconfigure_watch_inner"; "fn apply_actual_watch_move"; "fn spawn_event_loop"; "async fn notify_subscribers"; "pub(crate) async fn send_paths_for_test";
        "pub(crate) fn spawn_event_loop_for_test"; "pub(crate) fn watch_counts_for_test";
      ] }
  let all = [
    impl_subscriber_state (); impl_receiver (); impl_watch_sender (); clone_for_watch_sender ();
    drop_for_watch_sender (); impl_path_watch_counts (); impl_throttled_watch_receiver (); impl_debounced_watch_receiver ();
    impl_file_watcher_subscriber (); drop_for_file_watcher_subscriber (); impl_watch_registration (); default_for_watch_registration ();
    drop_for_watch_registration (); impl_file_watcher ();
  ]
end

module ExecServerProtocolSrcCapabilities = struct
  let impl_executor_capability_discovery_v2_snapshot () : impl_block =
    { source = "exec-server-protocol/src/capabilities.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutorCapabilityDiscoveryV2Snapshot"; where_clause = "";
      attributes = []; header = "impl ExecutorCapabilityDiscoveryV2Snapshot"; members = ["pub fn same_discovery"] }
  let debug_for_executor_plugin () : impl_block =
    { source = "exec-server-protocol/src/capabilities.rs"; kind = Trait; trait_name = "fmt::Debug"; self_type = "ExecutorPlugin"; where_clause = "";
      attributes = []; header = "impl fmt::Debug for ExecutorPlugin"; members = ["fn fmt"] }
  let debug_for_executor_skill () : impl_block =
    { source = "exec-server-protocol/src/capabilities.rs"; kind = Trait; trait_name = "fmt::Debug"; self_type = "ExecutorSkill"; where_clause = "";
      attributes = []; header = "impl fmt::Debug for ExecutorSkill"; members = ["fn fmt"] }
  let all = [
    impl_executor_capability_discovery_v2_snapshot (); debug_for_executor_plugin (); debug_for_executor_skill ();
  ]
end

module ExecServerProtocolSrcProcessId = struct
  let impl_process_id () : impl_block =
    { source = "exec-server-protocol/src/process_id.rs"; kind = Inherent; trait_name = ""; self_type = "ProcessId"; where_clause = "";
      attributes = []; header = "impl ProcessId"; members = ["pub fn new"; "pub fn as_str"; "pub fn into_inner"] }
  let deref_for_process_id () : impl_block =
    { source = "exec-server-protocol/src/process_id.rs"; kind = Trait; trait_name = "Deref"; self_type = "ProcessId"; where_clause = "";
      attributes = []; header = "impl Deref for ProcessId"; members = ["type Target"; "fn deref"] }
  let borrow_for_process_id () : impl_block =
    { source = "exec-server-protocol/src/process_id.rs"; kind = Trait; trait_name = "Borrow<str>"; self_type = "ProcessId"; where_clause = "";
      attributes = []; header = "impl Borrow<str> for ProcessId"; members = ["fn borrow"] }
  let as_ref_for_process_id () : impl_block =
    { source = "exec-server-protocol/src/process_id.rs"; kind = Trait; trait_name = "AsRef<str>"; self_type = "ProcessId"; where_clause = "";
      attributes = []; header = "impl AsRef<str> for ProcessId"; members = ["fn as_ref"] }
  let display_for_process_id () : impl_block =
    { source = "exec-server-protocol/src/process_id.rs"; kind = Trait; trait_name = "fmt::Display"; self_type = "ProcessId"; where_clause = "";
      attributes = []; header = "impl fmt::Display for ProcessId"; members = ["fn fmt"] }
  let from_for_process_id () : impl_block =
    { source = "exec-server-protocol/src/process_id.rs"; kind = Trait; trait_name = "From<String>"; self_type = "ProcessId"; where_clause = "";
      attributes = []; header = "impl From<String> for ProcessId"; members = ["fn from"] }
  let from_for_process_id_2 () : impl_block =
    { source = "exec-server-protocol/src/process_id.rs"; kind = Trait; trait_name = "From<&str>"; self_type = "ProcessId"; where_clause = "";
      attributes = []; header = "impl From<&str> for ProcessId"; members = ["fn from"] }
  let from_for_process_id_3 () : impl_block =
    { source = "exec-server-protocol/src/process_id.rs"; kind = Trait; trait_name = "From<&String>"; self_type = "ProcessId"; where_clause = "";
      attributes = []; header = "impl From<&String> for ProcessId"; members = ["fn from"] }
  let from_for_string () : impl_block =
    { source = "exec-server-protocol/src/process_id.rs"; kind = Trait; trait_name = "From<ProcessId>"; self_type = "String"; where_clause = "";
      attributes = []; header = "impl From<ProcessId> for String"; members = ["fn from"] }
  let all = [
    impl_process_id (); deref_for_process_id (); borrow_for_process_id (); as_ref_for_process_id ();
    display_for_process_id (); from_for_process_id (); from_for_process_id_2 (); from_for_process_id_3 ();
    from_for_string ();
  ]
end

module ExecServerProtocolSrcProtocol = struct
  let impl_byte_chunk () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Inherent; trait_name = ""; self_type = "ByteChunk"; where_clause = "";
      attributes = []; header = "impl ByteChunk"; members = ["pub fn into_inner"] }
  let from_for_byte_chunk () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Trait; trait_name = "From<Vec<u8>>"; self_type = "ByteChunk"; where_clause = "";
      attributes = []; header = "impl From<Vec<u8>> for ByteChunk"; members = ["fn from"] }
  let as_ref_for_byte_chunk () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Trait; trait_name = "AsRef<[u8]>"; self_type = "ByteChunk"; where_clause = "";
      attributes = []; header = "impl AsRef<[u8]> for ByteChunk"; members = ["fn as_ref"] }
  let impl_environment_capabilities () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Inherent; trait_name = ""; self_type = "EnvironmentCapabilities"; where_clause = "";
      attributes = []; header = "impl EnvironmentCapabilities"; members = ["pub fn network_proxy"] }
  let impl_environment_info () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Inherent; trait_name = ""; self_type = "EnvironmentInfo"; where_clause = "";
      attributes = []; header = "impl EnvironmentInfo"; members = ["pub fn local_temporary_directories"; "fn local_temporary_directories_with_cwd"; "pub fn local"] }
  let from_for_shell_info () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Trait; trait_name = "From<DetectedShell>"; self_type = "ShellInfo"; where_clause = "";
      attributes = []; header = "impl From<DetectedShell> for ShellInfo"; members = ["fn from"] }
  let impl_exec_params () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Inherent; trait_name = ""; self_type = "ExecParams"; where_clause = "";
      attributes = []; header = "impl ExecParams"; members = ["pub fn requests_transparent_tcp"] }
  let from_for_exec_params () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Trait; trait_name = "From<WireExecParams>"; self_type = "ExecParams"; where_clause = "";
      attributes = []; header = "impl From<WireExecParams> for ExecParams"; members = ["fn from"] }
  let impl_process_start_error_data () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Inherent; trait_name = ""; self_type = "ProcessStartErrorData"; where_clause = "";
      attributes = []; header = "impl ProcessStartErrorData"; members = ["pub fn attach_to"] }
  let from_for_wire () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Trait; trait_name = "From<$request>"; self_type = "$wire"; where_clause = "";
      attributes = []; header = "impl From<$request> for $wire"; members = ["fn from"] }
  let impl_wire () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Inherent; trait_name = ""; self_type = "$wire"; where_clause = "";
      attributes = []; header = "impl $wire"; members = ["pub fn try_into_request"] }
  let impl_wire_capability_root_discover_request () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Inherent; trait_name = ""; self_type = "WireCapabilityRootDiscoverRequest"; where_clause = "";
      attributes = []; header = "impl WireCapabilityRootDiscoverRequest"; members = ["pub fn try_into_request"] }
  let impl_wire_capability_roots_discover_params () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Inherent; trait_name = ""; self_type = "WireCapabilityRootsDiscoverParams"; where_clause = "";
      attributes = []; header = "impl WireCapabilityRootsDiscoverParams"; members = ["pub fn try_into_request"] }
  let impl_executor_capability_discovery_snapshot () : impl_block =
    { source = "exec-server-protocol/src/protocol.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutorCapabilityDiscoverySnapshot"; where_clause = "";
      attributes = []; header = "impl ExecutorCapabilityDiscoverySnapshot"; members = ["pub fn new"; "pub fn roots"; "pub fn sandbox_contexts"] }
  let all = [
    impl_byte_chunk (); from_for_byte_chunk (); as_ref_for_byte_chunk (); impl_environment_capabilities ();
    impl_environment_info (); from_for_shell_info (); impl_exec_params (); from_for_exec_params ();
    impl_process_start_error_data (); from_for_wire (); impl_wire (); impl_wire_capability_root_discover_request ();
    impl_wire_capability_roots_discover_params (); impl_executor_capability_discovery_snapshot ();
  ]
end

module ExecServerProtocolSrcRpc = struct
  let display_for_request_id () : impl_block =
    { source = "exec-server-protocol/src/rpc.rs"; kind = Trait; trait_name = "fmt::Display"; self_type = "RequestId"; where_clause = "";
      attributes = []; header = "impl fmt::Display for RequestId"; members = ["fn fmt"] }
  let deserialize_for_jsonrpc_message () : impl_block =
    { source = "exec-server-protocol/src/rpc.rs"; kind = Trait; trait_name = "Deserialize<'de>"; self_type = "JSONRPCMessage"; where_clause = "";
      attributes = []; header = "impl<'de> Deserialize<'de> for JSONRPCMessage"; members = ["fn deserialize"] }
  let deserialize_seed_for_bounded_value_seed () : impl_block =
    { source = "exec-server-protocol/src/rpc.rs"; kind = Trait; trait_name = "DeserializeSeed<'de>"; self_type = "BoundedValueSeed<'_>"; where_clause = "";
      attributes = []; header = "impl<'de> DeserializeSeed<'de> for BoundedValueSeed<'_>"; members = ["type Value"; "fn deserialize"] }
  let visitor_for_bounded_value_visitor () : impl_block =
    { source = "exec-server-protocol/src/rpc.rs"; kind = Trait; trait_name = "Visitor<'de>"; self_type = "BoundedValueVisitor<'_>"; where_clause = "";
      attributes = []; header = "impl<'de> Visitor<'de> for BoundedValueVisitor<'_>";
      members = [
        "type Value"; "fn expecting"; "fn visit_bool"; "fn visit_i64"; "fn visit_u64"; "fn visit_f64"; "fn visit_str"; "fn visit_string"; "fn visit_none"; "fn visit_some";
        "fn visit_unit"; "fn visit_seq"; "fn visit_map";
      ] }
  let all = [
    display_for_request_id (); deserialize_for_jsonrpc_message (); deserialize_seed_for_bounded_value_seed (); visitor_for_bounded_value_visitor ();
  ]
end

module CodeModeSrcDisabled = struct
  let code_mode_session_provider_for_disabled_code_mode_session_provider () : impl_block =
    { source = "code-mode/src/disabled.rs"; kind = Trait; trait_name = "CodeModeSessionProvider"; self_type = "DisabledCodeModeSessionProvider"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionProvider for DisabledCodeModeSessionProvider"; members = ["fn availability"; "fn create_session"; "fn create_session_with_limits"] }
  let all = [
    code_mode_session_provider_for_disabled_code_mode_session_provider ();
  ]
end

module CodeModeSrcToolCatalog = struct
  let impl_catalog_admission () : impl_block =
    { source = "code-mode/src/tool_catalog.rs"; kind = Inherent; trait_name = ""; self_type = "CatalogAdmission"; where_clause = "";
      attributes = []; header = "impl CatalogAdmission"; members = ["pub(crate) fn prepare"; "pub(crate) fn revision"; "pub(crate) fn reuses_catalog"; "pub(crate) fn accepted"] }
  let all = [
    impl_catalog_admission ();
  ]
end

module CodeModeSrcGrpcSessionCallbacks = struct
  let impl_session_inner () : impl_block =
    { source = "code-mode/src/grpc_session/callbacks.rs"; kind = Inherent; trait_name = ""; self_type = "SessionInner"; where_clause = "";
      attributes = []; header = "impl SessionInner";
      members = [
        "pub(super) fn spawn_session_events"; "pub(super) fn spawn_tool_subscription"; "fn spawn_stream"; "fn handle_session_event"; "fn handle_tool_call"; "async fn invoke_tool";
        "async fn complete_tool_call"; "fn handle_notification"; "async fn deliver_notification";
      ] }
  let all = [
    impl_session_inner ();
  ]
end

module CodeModeSrcGrpcSessionDeadline = struct
  let display_for_grpc_session_open_error () : impl_block =
    { source = "code-mode/src/grpc_session/deadline.rs"; kind = Trait; trait_name = "Display"; self_type = "GrpcSessionOpenError"; where_clause = "";
      attributes = []; header = "impl Display for GrpcSessionOpenError"; members = ["fn fmt"] }
  let error_for_grpc_session_open_error () : impl_block =
    { source = "code-mode/src/grpc_session/deadline.rs"; kind = Trait; trait_name = "std::error::Error"; self_type = "GrpcSessionOpenError"; where_clause = "";
      attributes = []; header = "impl std::error::Error for GrpcSessionOpenError"; members = [] }
  let from_for_grpc_session_open_error () : impl_block =
    { source = "code-mode/src/grpc_session/deadline.rs"; kind = Trait; trait_name = "From<T>"; self_type = "GrpcSessionOpenError"; where_clause = "";
      attributes = []; header = "impl<T: Into<String>> From<T> for GrpcSessionOpenError"; members = ["fn from"] }
  let all = [
    display_for_grpc_session_open_error (); error_for_grpc_session_open_error (); from_for_grpc_session_open_error ();
  ]
end

module CodeModeSrcGrpcSessionGeneration = struct
  let code_mode_session_delegate_for_generation_delegate () : impl_block =
    { source = "code-mode/src/grpc_session/generation.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "GenerationDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for GenerationDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    code_mode_session_delegate_for_generation_delegate ();
  ]
end

module CodeModeSrcGrpcSessionGenerationTests = struct
  let code_mode_session_delegate_for_recording_delegate () : impl_block =
    { source = "code-mode/src/grpc_session/generation_tests.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "RecordingDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for RecordingDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    code_mode_session_delegate_for_recording_delegate ();
  ]
end

module CodeModeSrcGrpcSessionMod = struct
  let impl_grpc_code_mode_session_provider () : impl_block =
    { source = "code-mode/src/grpc_session/mod.rs"; kind = Inherent; trait_name = ""; self_type = "GrpcCodeModeSessionProvider"; where_clause = "";
      attributes = []; header = "impl GrpcCodeModeSessionProvider";
      members = [
        "pub fn new"; "pub fn with_http_client_factory"; "pub fn with_channel"; "pub fn with_transport"; "fn from_transport"; "pub async fn open_session"; "async fn open_binding";
      ] }
  let code_mode_session_provider_for_grpc_code_mode_session_provider () : impl_block =
    { source = "code-mode/src/grpc_session/mod.rs"; kind = Trait; trait_name = "CodeModeSessionProvider"; self_type = "GrpcCodeModeSessionProvider"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionProvider for GrpcCodeModeSessionProvider"; members = ["fn sample_process_metrics"; "fn create_session"; "fn create_session_with_limits"; "fn create_session_with_options"] }
  let drop_for_opening_session () : impl_block =
    { source = "code-mode/src/grpc_session/mod.rs"; kind = Trait; trait_name = "Drop"; self_type = "OpeningSession"; where_clause = "";
      attributes = []; header = "impl Drop for OpeningSession"; members = ["fn drop"] }
  let code_mode_session_for_grpc_code_mode_session () : impl_block =
    { source = "code-mode/src/grpc_session/mod.rs"; kind = Trait; trait_name = "CodeModeSession"; self_type = "GrpcCodeModeSession"; where_clause = "";
      attributes = []; header = "impl CodeModeSession for GrpcCodeModeSession"; members = ["fn output_truncation"; "fn execute"; "fn wait"; "fn terminate"; "fn shutdown"] }
  let drop_for_grpc_code_mode_session () : impl_block =
    { source = "code-mode/src/grpc_session/mod.rs"; kind = Trait; trait_name = "Drop"; self_type = "GrpcCodeModeSession"; where_clause = "";
      attributes = []; header = "impl Drop for GrpcCodeModeSession"; members = ["fn drop"] }
  let impl_session_inner () : impl_block =
    { source = "code-mode/src/grpc_session/mod.rs"; kind = Inherent; trait_name = ""; self_type = "SessionInner"; where_clause = "";
      attributes = []; header = "impl SessionInner";
      members = [
        "pub(super) fn client"; "pub(super) fn request"; "pub(super) fn require_open"; "pub(super) fn report_closed_cell"; "pub(super) fn fail"; "fn close_state";
        "fn request_shutdown"; "async fn drive_shutdown";
      ] }
  let all = [
    impl_grpc_code_mode_session_provider (); code_mode_session_provider_for_grpc_code_mode_session_provider (); drop_for_opening_session (); code_mode_session_for_grpc_code_mode_session ();
    drop_for_grpc_code_mode_session (); impl_session_inner ();
  ]
end

module CodeModeSrcGrpcSessionOperations = struct
  let drop_for_execution_ownership () : impl_block =
    { source = "code-mode/src/grpc_session/operations.rs"; kind = Trait; trait_name = "Drop"; self_type = "ExecutionOwnership"; where_clause = "";
      attributes = []; header = "impl Drop for ExecutionOwnership"; members = ["fn drop"] }
  let impl_session_inner () : impl_block =
    { source = "code-mode/src/grpc_session/operations.rs"; kind = Inherent; trait_name = ""; self_type = "SessionInner"; where_clause = "";
      attributes = []; header = "impl SessionInner";
      members = [
        "pub(super) async fn execute"; "async fn drive_execution"; "async fn drive_execution_outcome"; "pub(super) async fn wait"; "fn watch_yield"; "pub(super) async fn terminate";
        "async fn validate_wait_cell"; "async fn settle_notifications"; "fn prune_wait_slots";
      ] }
  let impl_wait_cancellation () : impl_block =
    { source = "code-mode/src/grpc_session/operations.rs"; kind = Inherent; trait_name = ""; self_type = "WaitCancellation"; where_clause = "";
      attributes = []; header = "impl WaitCancellation"; members = ["fn disarm"] }
  let drop_for_wait_cancellation () : impl_block =
    { source = "code-mode/src/grpc_session/operations.rs"; kind = Trait; trait_name = "Drop"; self_type = "WaitCancellation"; where_clause = "";
      attributes = []; header = "impl Drop for WaitCancellation"; members = ["fn drop"] }
  let all = [
    drop_for_execution_ownership (); impl_session_inner (); impl_wait_cancellation (); drop_for_wait_cancellation ();
  ]
end

module CodeModeSrcGrpcSessionReconnect = struct
  let impl_reconnectable_session () : impl_block =
    { source = "code-mode/src/grpc_session/reconnect.rs"; kind = Inherent; trait_name = ""; self_type = "ReconnectableSession"; where_clause = "";
      attributes = []; header = "impl ReconnectableSession"; members = ["pub(super) fn new"; "pub(super) async fn initialize"] }
  let code_mode_session_for_reconnectable_session () : impl_block =
    { source = "code-mode/src/grpc_session/reconnect.rs"; kind = Trait; trait_name = "CodeModeSession"; self_type = "ReconnectableSession"; where_clause = "";
      attributes = []; header = "impl CodeModeSession for ReconnectableSession"; members = ["fn output_truncation"; "fn execute"; "fn wait"; "fn terminate"; "fn shutdown"] }
  let drop_for_reconnectable_session () : impl_block =
    { source = "code-mode/src/grpc_session/reconnect.rs"; kind = Trait; trait_name = "Drop"; self_type = "ReconnectableSession"; where_clause = "";
      attributes = []; header = "impl Drop for ReconnectableSession"; members = ["fn drop"] }
  let impl_reconnect_inner () : impl_block =
    { source = "code-mode/src/grpc_session/reconnect.rs"; kind = Inherent; trait_name = ""; self_type = "ReconnectInner"; where_clause = "";
      attributes = []; header = "impl ReconnectInner"; members = ["async fn binding_for_request"; "async fn get_or_open_binding"; "fn live_binding"; "fn binding"; "fn request_shutdown"] }
  let all = [
    impl_reconnectable_session (); code_mode_session_for_reconnectable_session (); drop_for_reconnectable_session (); impl_reconnect_inner ();
  ]
end

module CodeModeSrcGrpcSessionState = struct
  let impl_execution_record () : impl_block =
    { source = "code-mode/src/grpc_session/state.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutionRecord"; where_clause = "";
      attributes = []; header = "impl ExecutionRecord"; members = ["fn accept_cell"] }
  let impl_recent_ids () : impl_block =
    { source = "code-mode/src/grpc_session/state.rs"; kind = Inherent; trait_name = ""; self_type = "RecentIds"; where_clause = "";
      attributes = []; header = "impl RecentIds"; members = ["fn remember"; "fn remove"; "fn contains"] }
  let impl_session_state () : impl_block =
    { source = "code-mode/src/grpc_session/state.rs"; kind = Inherent; trait_name = ""; self_type = "SessionState"; where_clause = "";
      attributes = []; header = "impl SessionState";
      members = [
        "pub(super) fn with_client"; "pub(super) fn client"; "fn closed_error"; "pub(super) fn require_open"; "pub(super) fn begin_execution"; "pub(super) fn admit_execution";
        "pub(super) fn mark_execution_ready"; "pub(super) fn admit_invocation"; "pub(super) fn admit_notification"; "pub(super) fn finish_notification"; "pub(super) fn cancel_notifications";
        "pub(super) fn notification_cancellation"; "pub(super) fn cancel_invocation"; "pub(super) fn finish_invocation"; "pub(super) fn close_cell"; "pub(super) fn close";
        "fn close_execution_if_ready"; "pub(super) fn remove_execution"; "fn check_cell_ownership"; "fn revoke_execution_callbacks";
      ] }
  let all = [
    impl_execution_record (); impl_recent_ids (); impl_session_state ();
  ]
end

module CodeModeSrcGrpcSessionTransport = struct
  let impl_shared_transport () : impl_block =
    { source = "code-mode/src/grpc_session/transport.rs"; kind = Inherent; trait_name = ""; self_type = "SharedTransport"; where_clause = "";
      attributes = []; header = "impl SharedTransport"; members = ["pub(super) fn new"; "pub(super) fn with_channel"; "pub(super) fn with_transport"; "pub(super) async fn client"] }
  let all = [
    impl_shared_transport ();
  ]
end

module CodeModeHostSrcGrpcStdio = struct
  let connected_for_stdio_connection () : impl_block =
    { source = "code-mode-host/src/grpc_stdio.rs"; kind = Trait; trait_name = "Connected"; self_type = "StdioConnection"; where_clause = "";
      attributes = []; header = "impl Connected for StdioConnection"; members = ["type ConnectInfo"; "fn connect_info"] }
  let async_read_for_stdio_connection () : impl_block =
    { source = "code-mode-host/src/grpc_stdio.rs"; kind = Trait; trait_name = "AsyncRead"; self_type = "StdioConnection"; where_clause = "";
      attributes = []; header = "impl AsyncRead for StdioConnection"; members = ["fn poll_read"] }
  let async_write_for_stdio_connection () : impl_block =
    { source = "code-mode-host/src/grpc_stdio.rs"; kind = Trait; trait_name = "AsyncWrite"; self_type = "StdioConnection"; where_clause = "";
      attributes = []; header = "impl AsyncWrite for StdioConnection"; members = ["fn poll_write"; "fn poll_flush"; "fn poll_shutdown"] }
  let drop_for_stdio_connection () : impl_block =
    { source = "code-mode-host/src/grpc_stdio.rs"; kind = Trait; trait_name = "Drop"; self_type = "StdioConnection"; where_clause = "";
      attributes = []; header = "impl Drop for StdioConnection"; members = ["fn drop"] }
  let all = [
    connected_for_stdio_connection (); async_read_for_stdio_connection (); async_write_for_stdio_connection (); drop_for_stdio_connection ();
  ]
end

module CodeModeHostSrcLib = struct
  let impl_host_limits () : impl_block =
    { source = "code-mode-host/src/lib.rs"; kind = Inherent; trait_name = ""; self_type = "HostLimits"; where_clause = "";
      attributes = []; header = "impl HostLimits"; members = ["fn new"; "fn request_permit"; "fn cell_permit"] }
  let all = [
    impl_host_limits ();
  ]
end

module CodeModeHostSrcProcessMetrics = struct
  let impl_process_metrics () : impl_block =
    { source = "code-mode-host/src/process_metrics.rs"; kind = Inherent; trait_name = ""; self_type = "ProcessMetrics"; where_clause = "";
      attributes = []; header = "impl ProcessMetrics"; members = ["pub(crate) fn new"; "pub(crate) async fn sample"] }
  let all = [
    impl_process_metrics ();
  ]
end

module CodeModeHostSrcGrpcDelegate = struct
  let impl_grpc_delegate () : impl_block =
    { source = "code-mode-host/src/grpc/delegate.rs"; kind = Inherent; trait_name = ""; self_type = "GrpcDelegate"; where_clause = "";
      attributes = []; header = "impl GrpcDelegate"; members = ["pub(super) fn new"] }
  let code_mode_session_delegate_for_grpc_delegate () : impl_block =
    { source = "code-mode-host/src/grpc/delegate.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "GrpcDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for GrpcDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let drop_for_pending_tool_call () : impl_block =
    { source = "code-mode-host/src/grpc/delegate.rs"; kind = Trait; trait_name = "Drop"; self_type = "PendingToolCall"; where_clause = "";
      attributes = []; header = "impl Drop for PendingToolCall"; members = ["fn drop"] }
  let all = [
    impl_grpc_delegate (); code_mode_session_delegate_for_grpc_delegate (); drop_for_pending_tool_call ();
  ]
end

module CodeModeHostSrcGrpcEvents = struct
  let impl_event_sender () : impl_block =
    { source = "code-mode-host/src/grpc/events.rs"; kind = Inherent; trait_name = ""; self_type = "EventSender"; where_clause = "";
      attributes = []; header = "impl EventSender"; members = ["pub(super) fn new"; "pub(super) async fn shutdown"; "pub(super) async fn send"; "pub(super) fn send_now"; "fn enqueue"] }
  let all = [
    impl_event_sender ();
  ]
end

module CodeModeHostSrcGrpcMod = struct
  let impl_grpc_code_mode_host () : impl_block =
    { source = "code-mode-host/src/grpc/mod.rs"; kind = Inherent; trait_name = ""; self_type = "GrpcCodeModeHost"; where_clause = "";
      attributes = []; header = "impl GrpcCodeModeHost";
      members = [
        "pub fn new"; "pub fn with_tool_preloads"; "pub fn with_process_metrics"; "async fn open_session_request"; "async fn close_session_request"; "async fn subscribe_request";
        "async fn complete_tool_request"; "async fn acknowledge_notification_request"; "async fn execute_request"; "async fn wait_request"; "async fn cancel_wait_request";
        "async fn yield_observation_request"; "async fn terminate_request";
      ] }
  let default_for_grpc_code_mode_host () : impl_block =
    { source = "code-mode-host/src/grpc/mod.rs"; kind = Trait; trait_name = "Default"; self_type = "GrpcCodeModeHost"; where_clause = "";
      attributes = []; header = "impl Default for GrpcCodeModeHost"; members = ["fn default"] }
  let code_mode_host_for_grpc_code_mode_host () : impl_block =
    { source = "code-mode-host/src/grpc/mod.rs"; kind = Trait; trait_name = "CodeModeHost"; self_type = "GrpcCodeModeHost"; where_clause = "";
      attributes = []; header = "impl CodeModeHost for GrpcCodeModeHost";
      members = [
        "fn get_process_metrics"; "type OpenSessionStream"; "type SubscribeToToolCallsStream"; "type ExecuteStream"; "fn open_session"; "fn close_session"; "fn subscribe_to_tool_calls";
        "fn complete_tool_call"; "fn acknowledge_notification"; "fn execute"; "fn wait"; "fn cancel_wait"; "fn yield_observation"; "fn terminate";
      ] }
  let impl_execution_admission () : impl_block =
    { source = "code-mode-host/src/grpc/mod.rs"; kind = Inherent; trait_name = ""; self_type = "ExecutionAdmission"; where_clause = "";
      attributes = []; header = "impl ExecutionAdmission"; members = ["fn disarm"] }
  let drop_for_execution_admission () : impl_block =
    { source = "code-mode-host/src/grpc/mod.rs"; kind = Trait; trait_name = "Drop"; self_type = "ExecutionAdmission"; where_clause = "";
      attributes = []; header = "impl Drop for ExecutionAdmission"; members = ["fn drop"] }
  let all = [
    impl_grpc_code_mode_host (); default_for_grpc_code_mode_host (); code_mode_host_for_grpc_code_mode_host (); impl_execution_admission ();
    drop_for_execution_admission ();
  ]
end

module CodeModeHostSrcGrpcRouting = struct
  let impl_grpc_session () : impl_block =
    { source = "code-mode-host/src/grpc/routing.rs"; kind = Inherent; trait_name = ""; self_type = "GrpcSession"; where_clause = "";
      attributes = []; header = "impl GrpcSession"; members = ["pub(super) fn subscribe"; "pub(super) async fn dispatch_tool"; "pub(super) fn complete_invocation"; "pub(super) fn cancel_invocation"] }
  let all = [
    impl_grpc_session ();
  ]
end

module CodeModeHostSrcGrpcSession = struct
  let impl_grpc_host_state () : impl_block =
    { source = "code-mode-host/src/grpc/session.rs"; kind = Inherent; trait_name = ""; self_type = "GrpcHostState"; where_clause = "";
      attributes = []; header = "impl GrpcHostState";
      members = [
        "pub(super) fn new"; "pub(super) fn open_session"; "pub(super) fn session"; "pub(super) async fn close_session"; "async fn close_lease"; "pub(super) fn request_permit";
        "pub(super) fn cell_permit"; "pub(super) fn control_permit";
      ] }
  let impl_grpc_session () : impl_block =
    { source = "code-mode-host/src/grpc/session.rs"; kind = Inherent; trait_name = ""; self_type = "GrpcSession"; where_clause = "";
      attributes = []; header = "impl GrpcSession";
      members = [
        "fn new"; "async fn shutdown"; "pub(super) async fn terminate"; "pub(super) fn reserve_execution"; "pub(super) fn admit_execution"; "pub(super) fn abandon_execution";
        "pub(super) async fn execution_id"; "pub(super) fn close_cell"; "fn send_cell_closed"; "pub(super) fn delegate_permit"; "pub(super) async fn send_event";
        "pub(super) fn send_event_now";
      ] }
  let impl_bounded_ids () : impl_block =
    { source = "code-mode-host/src/grpc/session.rs"; kind = Inherent; trait_name = ""; self_type = "BoundedIds<T>"; where_clause = "where T: Clone + Eq + Hash,";
      attributes = []; header = "impl<T> BoundedIds<T> where T: Clone + Eq + Hash,"; members = ["pub(super) fn remember"; "pub(super) fn contains"; "pub(super) fn remove"] }
  let all = [
    impl_grpc_host_state (); impl_grpc_session (); impl_bounded_ids ();
  ]
end

module CodeModeHostSrcGrpcWaits = struct
  let impl_wait_registration () : impl_block =
    { source = "code-mode-host/src/grpc/waits.rs"; kind = Inherent; trait_name = ""; self_type = "WaitRegistration"; where_clause = "";
      attributes = []; header = "impl WaitRegistration"; members = ["pub(super) fn new"; "pub(super) fn cancellation"; "pub(super) fn yield_signal"] }
  let drop_for_wait_registration () : impl_block =
    { source = "code-mode-host/src/grpc/waits.rs"; kind = Trait; trait_name = "Drop"; self_type = "WaitRegistration"; where_clause = "";
      attributes = []; header = "impl Drop for WaitRegistration"; members = ["fn drop"] }
  let impl_grpc_session () : impl_block =
    { source = "code-mode-host/src/grpc/waits.rs"; kind = Inherent; trait_name = ""; self_type = "GrpcSession"; where_clause = "";
      attributes = []; header = "impl GrpcSession"; members = ["pub(super) fn yield_execution"; "pub(super) fn yield_wait"; "pub(super) fn retire_execution_observation"; "pub(super) async fn cancel_wait"] }
  let all = [
    impl_wait_registration (); drop_for_wait_registration (); impl_grpc_session ();
  ]
end

module CodeModeHostTestsCapacity = struct
  let code_mode_session_delegate_for_blocking_delegate () : impl_block =
    { source = "code-mode-host/tests/capacity.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "BlockingDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for BlockingDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    code_mode_session_delegate_for_blocking_delegate ();
  ]
end

module CodeModeHostTestsGrpc = struct
  let code_mode_session_delegate_for_panicking_delegate () : impl_block =
    { source = "code-mode-host/tests/grpc.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "PanickingDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for PanickingDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let code_mode_session_delegate_for_self_cancelling_tool_delegate () : impl_block =
    { source = "code-mode-host/tests/grpc.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "SelfCancellingToolDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for SelfCancellingToolDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    code_mode_session_delegate_for_panicking_delegate (); code_mode_session_delegate_for_self_cancelling_tool_delegate ();
  ]
end

module CodeModeHostTestsGrpcNotifications = struct
  let impl_blocking_notification_delegate () : impl_block =
    { source = "code-mode-host/tests/grpc_notifications.rs"; kind = Inherent; trait_name = ""; self_type = "BlockingNotificationDelegate"; where_clause = "";
      attributes = []; header = "impl BlockingNotificationDelegate"; members = ["fn new"] }
  let code_mode_session_delegate_for_blocking_notification_delegate () : impl_block =
    { source = "code-mode-host/tests/grpc_notifications.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "BlockingNotificationDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for BlockingNotificationDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    impl_blocking_notification_delegate (); code_mode_session_delegate_for_blocking_notification_delegate ();
  ]
end

module CodeModeHostTestsSettled = struct
  let code_mode_session_delegate_for_slow_delegate () : impl_block =
    { source = "code-mode-host/tests/settled.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "SlowDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for SlowDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    code_mode_session_delegate_for_slow_delegate ();
  ]
end

module CodeModeHostTestsStdio = struct
  let code_mode_session_delegate_for_oversized_result_delegate () : impl_block =
    { source = "code-mode-host/tests/stdio.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "OversizedResultDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for OversizedResultDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let impl_cancellation_delegate () : impl_block =
    { source = "code-mode-host/tests/stdio.rs"; kind = Inherent; trait_name = ""; self_type = "CancellationDelegate"; where_clause = "";
      attributes = []; header = "impl CancellationDelegate"; members = ["fn new"; "async fn slow_tool_cancelled"] }
  let code_mode_session_delegate_for_cancellation_delegate () : impl_block =
    { source = "code-mode-host/tests/stdio.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "CancellationDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for CancellationDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    code_mode_session_delegate_for_oversized_result_delegate (); impl_cancellation_delegate (); code_mode_session_delegate_for_cancellation_delegate ();
  ]
end

module CodeModeHostTestsSupportHost = struct
  let impl_host_harness () : impl_block =
    { source = "code-mode-host/tests/support/host.rs"; kind = Inherent; trait_name = ""; self_type = "HostHarness"; where_clause = "";
      attributes = []; header = "impl HostHarness"; members = ["pub(crate) async fn start"] }
  let all = [
    impl_host_harness ();
  ]
end

module CodeModeHostTestsSupportLargeToolDelegate = struct
  let code_mode_session_delegate_for_large_tool_result_delegate () : impl_block =
    { source = "code-mode-host/tests/support/large_tool_delegate.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "LargeToolResultDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for LargeToolResultDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    code_mode_session_delegate_for_large_tool_result_delegate ();
  ]
end

module CodeModeHostTestsSupportRecordingDelegate = struct
  let code_mode_session_delegate_for_recording_delegate () : impl_block =
    { source = "code-mode-host/tests/support/recording_delegate.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "RecordingDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for RecordingDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    code_mode_session_delegate_for_recording_delegate ();
  ]
end

module CodeModeProtocolSrcJsonSchemaTypes = struct
  let impl_json_schema_type_renderer () : impl_block =
    { source = "code-mode-protocol/src/json_schema_types.rs"; kind = Inherent; trait_name = ""; self_type = "JsonSchemaTypeRenderer<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> JsonSchemaTypeRenderer<'a>";
      members = [
        "fn new"; "fn render"; "fn render_in_context"; "fn render_map"; "fn render_composition"; "fn render_base_type"; "fn render_ref"; "fn render_type_keyword";
        "fn render_array"; "fn append_additional_properties_line"; "fn render_object_property"; "fn render_object"; "fn finish_render"; "fn render_literal"; "fn consume_render_work";
        "fn push_render_line";
      ] }
  let all = [
    impl_json_schema_type_renderer ();
  ]
end

module CodeModeProtocolSrcRuntime = struct
  let from_for_terminate_request () : impl_block =
    { source = "code-mode-protocol/src/runtime.rs"; kind = Trait; trait_name = "From<CellId>"; self_type = "TerminateRequest"; where_clause = "";
      attributes = []; header = "impl From<CellId> for TerminateRequest"; members = ["fn from"] }
  let impl_wait_outcome () : impl_block =
    { source = "code-mode-protocol/src/runtime.rs"; kind = Inherent; trait_name = ""; self_type = "WaitOutcome"; where_clause = "";
      attributes = []; header = "impl WaitOutcome"; members = ["pub fn result_buffered_for"; "pub fn code_mode_host_duration"; "pub fn with_code_mode_host_duration"] }
  let from_for_runtime_response () : impl_block =
    { source = "code-mode-protocol/src/runtime.rs"; kind = Trait; trait_name = "From<WaitOutcome>"; self_type = "RuntimeResponse"; where_clause = "";
      attributes = []; header = "impl From<WaitOutcome> for RuntimeResponse"; members = ["fn from"] }
  let impl_runtime_response () : impl_block =
    { source = "code-mode-protocol/src/runtime.rs"; kind = Inherent; trait_name = ""; self_type = "RuntimeResponse"; where_clause = "";
      attributes = []; header = "impl RuntimeResponse"; members = ["pub fn code_mode_host_duration"; "pub fn with_code_mode_host_duration"] }
  let display_for_missing_code_mode_host_duration () : impl_block =
    { source = "code-mode-protocol/src/runtime.rs"; kind = Trait; trait_name = "fmt::Display"; self_type = "MissingCodeModeHostDuration"; where_clause = "";
      attributes = []; header = "impl fmt::Display for MissingCodeModeHostDuration"; members = ["fn fmt"] }
  let error_for_missing_code_mode_host_duration () : impl_block =
    { source = "code-mode-protocol/src/runtime.rs"; kind = Trait; trait_name = "Error"; self_type = "MissingCodeModeHostDuration"; where_clause = "";
      attributes = []; header = "impl Error for MissingCodeModeHostDuration"; members = [] }
  let all = [
    from_for_terminate_request (); impl_wait_outcome (); from_for_runtime_response (); impl_runtime_response ();
    display_for_missing_code_mode_host_duration (); error_for_missing_code_mode_host_duration ();
  ]
end

module CodeModeProtocolSrcSession = struct
  let impl_code_mode_tool_result () : impl_block =
    { source = "code-mode-protocol/src/session.rs"; kind = Inherent; trait_name = ""; self_type = "CodeModeToolResult"; where_clause = "";
      attributes = []; header = "impl CodeModeToolResult"; members = ["pub fn into_json"] }
  let from_for_code_mode_tool_result () : impl_block =
    { source = "code-mode-protocol/src/session.rs"; kind = Trait; trait_name = "From<JsonValue>"; self_type = "CodeModeToolResult"; where_clause = "";
      attributes = []; header = "impl From<JsonValue> for CodeModeToolResult"; members = ["fn from"] }
  let impl_cell_id () : impl_block =
    { source = "code-mode-protocol/src/session.rs"; kind = Inherent; trait_name = ""; self_type = "CellId"; where_clause = "";
      attributes = []; header = "impl CellId"; members = ["pub fn new"; "pub fn as_str"] }
  let as_ref_for_cell_id () : impl_block =
    { source = "code-mode-protocol/src/session.rs"; kind = Trait; trait_name = "AsRef<str>"; self_type = "CellId"; where_clause = "";
      attributes = []; header = "impl AsRef<str> for CellId"; members = ["fn as_ref"] }
  let display_for_cell_id () : impl_block =
    { source = "code-mode-protocol/src/session.rs"; kind = Trait; trait_name = "fmt::Display"; self_type = "CellId"; where_clause = "";
      attributes = []; header = "impl fmt::Display for CellId"; members = ["fn fmt"] }
  let impl_started_cell () : impl_block =
    { source = "code-mode-protocol/src/session.rs"; kind = Inherent; trait_name = ""; self_type = "StartedCell"; where_clause = "";
      attributes = []; header = "impl StartedCell"; members = ["pub fn new"; "pub fn from_result_receiver"; "pub fn from_future"; "pub async fn initial_response"] }
  let code_mode_session_delegate_for_noop_code_mode_session_delegate () : impl_block =
    { source = "code-mode-protocol/src/session.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "NoopCodeModeSessionDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for NoopCodeModeSessionDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    impl_code_mode_tool_result (); from_for_code_mode_tool_result (); impl_cell_id (); as_ref_for_cell_id ();
    display_for_cell_id (); impl_started_cell (); code_mode_session_delegate_for_noop_code_mode_session_delegate ();
  ]
end

module CodeModeProtocolSrcSharedCatalog = struct
  let impl_tool_definition () : impl_block =
    { source = "code-mode-protocol/src/shared_catalog.rs"; kind = Inherent; trait_name = ""; self_type = "ToolDefinition"; where_clause = "";
      attributes = []; header = "impl ToolDefinition"; members = ["pub fn shared_catalog"] }
  let impl_enabled_tool_metadata () : impl_block =
    { source = "code-mode-protocol/src/shared_catalog.rs"; kind = Inherent; trait_name = ""; self_type = "EnabledToolMetadata"; where_clause = "";
      attributes = []; header = "impl EnabledToolMetadata"; members = ["pub fn shared_catalog"] }
  let all = [
    impl_tool_definition (); impl_enabled_tool_metadata ();
  ]
end

module CodeModeProtocolSrcJsonSchemaTypesTypeExpression = struct
  let impl_type_expression () : impl_block =
    { source = "code-mode-protocol/src/json_schema_types/type_expression.rs"; kind = Inherent; trait_name = ""; self_type = "TypeExpression"; where_clause = "";
      attributes = []; header = "impl TypeExpression";
      members = [
        "pub(super) fn atom"; "pub(super) fn unknown"; "pub(super) fn is_unknown"; "pub(super) fn includes"; "pub(super) fn union"; "pub(super) fn intersection";
        "pub(super) fn rendered_len";
      ] }
  let display_for_type_expression () : impl_block =
    { source = "code-mode-protocol/src/json_schema_types/type_expression.rs"; kind = Trait; trait_name = "fmt::Display"; self_type = "TypeExpression"; where_clause = "";
      attributes = []; header = "impl fmt::Display for TypeExpression"; members = ["fn fmt"] }
  let write_for_byte_count () : impl_block =
    { source = "code-mode-protocol/src/json_schema_types/type_expression.rs"; kind = Trait; trait_name = "fmt::Write"; self_type = "ByteCount"; where_clause = "";
      attributes = []; header = "impl fmt::Write for ByteCount"; members = ["fn write_str"] }
  let all = [
    impl_type_expression (); display_for_type_expression (); write_for_byte_count ();
  ]
end

module CodeModeRuntimeSrcService = struct
  let impl_in_process_code_mode_session () : impl_block =
    { source = "code-mode-runtime/src/service.rs"; kind = Inherent; trait_name = ""; self_type = "InProcessCodeModeSession"; where_clause = "";
      attributes = []; header = "impl InProcessCodeModeSession";
      members = [
        "pub fn new"; "pub fn with_limits"; "pub fn with_options"; "pub fn with_options_and_tool_preloads"; "fn runtime_request"; "pub async fn execute"; "pub async fn execute_with_catalog";
        "pub async fn execute_to_pending"; "pub async fn wait"; "async fn begin_wait"; "pub async fn terminate"; "pub async fn wait_to_pending"; "pub async fn shutdown";
        "fn resolve_yield_timeout";
      ] }
  let default_for_in_process_code_mode_session () : impl_block =
    { source = "code-mode-runtime/src/service.rs"; kind = Trait; trait_name = "Default"; self_type = "InProcessCodeModeSession"; where_clause = "";
      attributes = []; header = "impl Default for InProcessCodeModeSession"; members = ["fn default"] }
  let code_mode_session_for_in_process_code_mode_session () : impl_block =
    { source = "code-mode-runtime/src/service.rs"; kind = Trait; trait_name = "CodeModeSession"; self_type = "InProcessCodeModeSession"; where_clause = "";
      attributes = []; header = "impl CodeModeSession for InProcessCodeModeSession"; members = ["fn output_truncation"; "fn execute"; "fn wait"; "fn terminate"; "fn shutdown"] }
  let session_runtime_delegate_for_protocol_delegate () : impl_block =
    { source = "code-mode-runtime/src/service.rs"; kind = Trait; trait_name = "runtime::SessionRuntimeDelegate"; self_type = "ProtocolDelegate"; where_clause = "";
      attributes = []; header = "impl runtime::SessionRuntimeDelegate for ProtocolDelegate"; members = ["async fn invoke_tool"; "async fn notify"; "fn cell_closed"] }
  let all = [
    impl_in_process_code_mode_session (); default_for_in_process_code_mode_session (); code_mode_session_for_in_process_code_mode_session (); session_runtime_delegate_for_protocol_delegate ();
  ]
end

module CodeModeRuntimeSrcServiceContractTests = struct
  let impl_held_notification_delegate () : impl_block =
    { source = "code-mode-runtime/src/service_contract_tests.rs"; kind = Inherent; trait_name = ""; self_type = "HeldNotificationDelegate"; where_clause = "";
      attributes = []; header = "impl HeldNotificationDelegate"; members = ["fn new"; "fn release_notification"] }
  let code_mode_session_delegate_for_held_notification_delegate () : impl_block =
    { source = "code-mode-runtime/src/service_contract_tests.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "HeldNotificationDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for HeldNotificationDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let impl_blocking_delegate () : impl_block =
    { source = "code-mode-runtime/src/service_contract_tests.rs"; kind = Inherent; trait_name = ""; self_type = "BlockingDelegate"; where_clause = "";
      attributes = []; header = "impl BlockingDelegate"; members = ["fn new"; "fn release_tool"] }
  let code_mode_session_delegate_for_blocking_delegate () : impl_block =
    { source = "code-mode-runtime/src/service_contract_tests.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "BlockingDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for BlockingDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    impl_held_notification_delegate (); code_mode_session_delegate_for_held_notification_delegate (); impl_blocking_delegate (); code_mode_session_delegate_for_blocking_delegate ();
  ]
end

module CodeModeRuntimeSrcServiceTests = struct
  let impl_releasable_tool_delegate () : impl_block =
    { source = "code-mode-runtime/src/service_tests.rs"; kind = Inherent; trait_name = ""; self_type = "ReleasableToolDelegate"; where_clause = "";
      attributes = []; header = "impl ReleasableToolDelegate"; members = ["fn release_tool"] }
  let code_mode_session_delegate_for_releasable_tool_delegate () : impl_block =
    { source = "code-mode-runtime/src/service_tests.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "ReleasableToolDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for ReleasableToolDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    impl_releasable_tool_delegate (); code_mode_session_delegate_for_releasable_tool_delegate ();
  ]
end

module CodeModeRuntimeSrcV8Init = struct
  let impl_v8_jit_mode () : impl_block =
    { source = "code-mode-runtime/src/v8_init.rs"; kind = Inherent; trait_name = ""; self_type = "V8JitMode"; where_clause = "";
      attributes = []; header = "impl V8JitMode"; members = ["fn description"] }
  let all = [
    impl_v8_jit_mode ();
  ]
end

module CodeModeRuntimeSrcCellActorCallbacksTests = struct
  let cell_host_for_panicking_callback_host () : impl_block =
    { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; kind = Trait; trait_name = "CellHost"; self_type = "PanickingCallbackHost"; where_clause = "";
      attributes = []; header = "impl CellHost for PanickingCallbackHost"; members = ["async fn invoke_tool"; "async fn notify"; "async fn commit_completion"; "async fn closed"] }
  let all = [
    cell_host_for_panicking_callback_host ();
  ]
end

module CodeModeRuntimeSrcCellActorMod = struct
  let impl_cell_actor () : impl_block =
    { source = "code-mode-runtime/src/cell_actor/mod.rs"; kind = Inherent; trait_name = ""; self_type = "CellActor"; where_clause = "";
      attributes = []; header = "impl CellActor"; members = ["pub(crate) fn prepare"] }
  let all = [
    impl_cell_actor ();
  ]
end

module CodeModeRuntimeSrcCellActorTests = struct
  let cell_host_for_test_host () : impl_block =
    { source = "code-mode-runtime/src/cell_actor/tests.rs"; kind = Trait; trait_name = "CellHost"; self_type = "TestHost"; where_clause = "";
      attributes = []; header = "impl CellHost for TestHost"; members = ["async fn invoke_tool"; "async fn notify"; "async fn commit_completion"; "async fn closed"] }
  let cell_host_for_recording_host () : impl_block =
    { source = "code-mode-runtime/src/cell_actor/tests.rs"; kind = Trait; trait_name = "CellHost"; self_type = "RecordingHost"; where_clause = "";
      attributes = []; header = "impl CellHost for RecordingHost"; members = ["async fn invoke_tool"; "async fn notify"; "async fn commit_completion"; "async fn closed"] }
  let all = [
    cell_host_for_test_host (); cell_host_for_recording_host ();
  ]
end

module CodeModeRuntimeSrcCellActorTypes = struct
  let impl_cell_handle () : impl_block =
    { source = "code-mode-runtime/src/cell_actor/types.rs"; kind = Inherent; trait_name = ""; self_type = "CellHandle"; where_clause = "";
      attributes = []; header = "impl CellHandle"; members = ["pub(super) fn new"; "pub(crate) fn observe"; "pub(crate) fn terminate"] }
  let impl_cell_state () : impl_block =
    { source = "code-mode-runtime/src/cell_actor/types.rs"; kind = Inherent; trait_name = ""; self_type = "CellState"; where_clause = "";
      attributes = []; header = "impl CellState";
      members = [
        "pub(crate) fn new"; "pub(crate) fn accepting_observations"; "pub(crate) fn request_termination"; "pub(crate) fn commit_completion"; "pub(crate) fn deliver_completion";
        "pub(crate) fn route_observation"; "pub(crate) fn finish_termination"; "pub(crate) fn tombstone"; "pub(crate) fn cancellation_token";
      ] }
  let all = [
    impl_cell_handle (); impl_cell_state ();
  ]
end

module CodeModeRuntimeSrcOutputMod = struct
  let impl_output_collector () : impl_block =
    { source = "code-mode-runtime/src/output/mod.rs"; kind = Inherent; trait_name = ""; self_type = "OutputCollector"; where_clause = "";
      attributes = []; header = "impl OutputCollector"; members = ["pub(crate) fn new"; "pub(crate) fn push"; "pub(crate) fn collect_error"; "pub(crate) fn take"; "pub(crate) fn try_deliver"; "pub(crate) fn into_collected_output"] }
  let from_for_collected_output () : impl_block =
    { source = "code-mode-runtime/src/output/mod.rs"; kind = Trait; trait_name = "From<Vec<OutputItem>>"; self_type = "CollectedOutput"; where_clause = "";
      attributes = []; header = "impl From<Vec<OutputItem>> for CollectedOutput"; members = ["fn from"] }
  let impl_collected_output () : impl_block =
    { source = "code-mode-runtime/src/output/mod.rs"; kind = Inherent; trait_name = ""; self_type = "CollectedOutput"; where_clause = "";
      attributes = []; header = "impl CollectedOutput"; members = ["fn push_gap"; "pub(crate) fn into_untruncated_items"] }
  let impl_output_omission () : impl_block =
    { source = "code-mode-runtime/src/output/mod.rs"; kind = Inherent; trait_name = ""; self_type = "OutputOmission"; where_clause = "";
      attributes = []; header = "impl OutputOmission"; members = ["fn combine"] }
  let all = [
    impl_output_collector (); from_for_collected_output (); impl_collected_output (); impl_output_omission ();
  ]
end

module CodeModeRuntimeSrcOutputOutputCollection = struct
  let impl_retained_item () : impl_block =
    { source = "code-mode-runtime/src/output/output_collection.rs"; kind = Inherent; trait_name = ""; self_type = "RetainedItem"; where_clause = "";
      attributes = []; header = "impl RetainedItem"; members = ["fn retain"; "fn text_suffix"; "fn content_bytes"; "fn omission"; "fn move_into"] }
  let impl_media_bytes () : impl_block =
    { source = "code-mode-runtime/src/output/output_collection.rs"; kind = Inherent; trait_name = ""; self_type = "MediaBytes"; where_clause = "";
      attributes = []; header = "impl MediaBytes"; members = ["fn admit"] }
  let default_for_bounded_output () : impl_block =
    { source = "code-mode-runtime/src/output/output_collection.rs"; kind = Trait; trait_name = "Default"; self_type = "BoundedOutput"; where_clause = "";
      attributes = []; header = "impl Default for BoundedOutput"; members = ["fn default"] }
  let impl_head_tail_output () : impl_block =
    { source = "code-mode-runtime/src/output/output_collection.rs"; kind = Inherent; trait_name = ""; self_type = "HeadTailOutput"; where_clause = "";
      attributes = []; header = "impl HeadTailOutput"; members = ["fn from_open"; "fn split_front"; "fn advance_front"; "fn trim"] }
  let impl_bounded_output () : impl_block =
    { source = "code-mode-runtime/src/output/output_collection.rs"; kind = Inherent; trait_name = ""; self_type = "BoundedOutput"; where_clause = "";
      attributes = []; header = "impl BoundedOutput"; members = ["pub(crate) fn push_error"; "pub(crate) fn push"; "fn push_retained"; "fn collect"; "pub(crate) fn into_collected_output"] }
  let all = [
    impl_retained_item (); impl_media_bytes (); default_for_bounded_output (); impl_head_tail_output ();
    impl_bounded_output ();
  ]
end

module CodeModeRuntimeSrcRuntimeEventChannel = struct
  let from_for_runtime_event_sender () : impl_block =
    { source = "code-mode-runtime/src/runtime/event_channel.rs"; kind = Trait; trait_name = "From<mpsc::UnboundedSender<RuntimeEvent>>"; self_type = "RuntimeEventSender"; where_clause = "";
      attributes = []; header = "impl From<mpsc::UnboundedSender<RuntimeEvent>> for RuntimeEventSender"; members = ["fn from"] }
  let impl_runtime_event_receiver () : impl_block =
    { source = "code-mode-runtime/src/runtime/event_channel.rs"; kind = Inherent; trait_name = ""; self_type = "RuntimeEventReceiver"; where_clause = "";
      attributes = []; header = "impl RuntimeEventReceiver"; members = ["pub(crate) async fn recv"] }
  let impl_runtime_event_sender () : impl_block =
    { source = "code-mode-runtime/src/runtime/event_channel.rs"; kind = Inherent; trait_name = ""; self_type = "RuntimeEventSender"; where_clause = "";
      attributes = []; header = "impl RuntimeEventSender"; members = ["pub(crate) fn blocking_send"] }
  let all = [
    from_for_runtime_event_sender (); impl_runtime_event_receiver (); impl_runtime_event_sender ();
  ]
end

module CodeModeRuntimeSrcRuntimeMcpResult = struct
  let impl_object () : impl_block =
    { source = "code-mode-runtime/src/runtime/mcp_result.rs"; kind = Inherent; trait_name = ""; self_type = "Object<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> Object<'a>"; members = ["fn field"] }
  let all = [
    impl_object ();
  ]
end

module CodeModeRuntimeSrcSessionRuntimeMod = struct
  let impl_session_runtime () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; kind = Inherent; trait_name = ""; self_type = "SessionRuntime"; where_clause = "";
      attributes = []; header = "impl SessionRuntime";
      members = [
        "pub(crate) fn new"; "pub(crate) fn new_with_task_failure_handler"; "pub(crate) async fn execute"; "pub(crate) async fn observe"; "pub(crate) async fn begin_observe";
        "pub(crate) async fn terminate"; "pub(crate) async fn shutdown"; "fn allocate_cell_id"; "async fn start_cell"; "fn begin_shutdown";
      ] }
  let drop_for_session_runtime () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; kind = Trait; trait_name = "Drop"; self_type = "SessionRuntime"; where_clause = "";
      attributes = []; header = "impl Drop for SessionRuntime"; members = ["fn drop"] }
  let impl_started_cell () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; kind = Inherent; trait_name = ""; self_type = "StartedCell"; where_clause = "";
      attributes = []; header = "impl StartedCell"; members = ["pub(crate) async fn initial_event"] }
  let impl_pending_event () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; kind = Inherent; trait_name = ""; self_type = "PendingEvent"; where_clause = "";
      attributes = []; header = "impl PendingEvent"; members = ["pub(crate) async fn event"] }
  let cell_host_for_runtime_cell_host () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; kind = Trait; trait_name = "CellHost"; self_type = "RuntimeCellHost<D>"; where_clause = "";
      attributes = []; header = "impl<D: SessionRuntimeDelegate> CellHost for RuntimeCellHost<D>"; members = ["async fn invoke_tool"; "async fn notify"; "async fn commit_completion"; "async fn closed"] }
  let all = [
    impl_session_runtime (); drop_for_session_runtime (); impl_started_cell (); impl_pending_event ();
    cell_host_for_runtime_cell_host ();
  ]
end

module CodeModeRuntimeSrcSessionRuntimeTests = struct
  let session_runtime_delegate_for_recording_delegate () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/tests.rs"; kind = Trait; trait_name = "SessionRuntimeDelegate"; self_type = "RecordingDelegate"; where_clause = "";
      attributes = []; header = "impl SessionRuntimeDelegate for RecordingDelegate"; members = ["async fn invoke_tool"; "async fn notify"; "fn cell_closed"] }
  let session_runtime_delegate_for_panicking_closed_delegate () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/tests.rs"; kind = Trait; trait_name = "SessionRuntimeDelegate"; self_type = "PanickingClosedDelegate"; where_clause = "";
      attributes = []; header = "impl SessionRuntimeDelegate for PanickingClosedDelegate"; members = ["async fn invoke_tool"; "async fn notify"; "fn cell_closed"] }
  let all = [
    session_runtime_delegate_for_recording_delegate (); session_runtime_delegate_for_panicking_closed_delegate ();
  ]
end

module CodeModeRuntimeSrcSessionRuntimeTypes = struct
  let impl_cell_id () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/types.rs"; kind = Inherent; trait_name = ""; self_type = "CellId"; where_clause = "";
      attributes = []; header = "impl CellId"; members = ["pub(crate) fn new"; "pub(crate) fn as_str"] }
  let display_for_cell_id () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/types.rs"; kind = Trait; trait_name = "fmt::Display"; self_type = "CellId"; where_clause = "";
      attributes = []; header = "impl fmt::Display for CellId"; members = ["fn fmt"] }
  let impl_observe_mode () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/types.rs"; kind = Inherent; trait_name = ""; self_type = "ObserveMode"; where_clause = "";
      attributes = []; header = "impl ObserveMode"; members = ["pub(crate) fn with_yield_signal"] }
  let from_for_observation () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/types.rs"; kind = Trait; trait_name = "From<ObserveMode>"; self_type = "Observation"; where_clause = "";
      attributes = []; header = "impl From<ObserveMode> for Observation"; members = ["fn from"] }
  let display_for_error () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/types.rs"; kind = Trait; trait_name = "fmt::Display"; self_type = "Error"; where_clause = "";
      attributes = []; header = "impl fmt::Display for Error"; members = ["fn fmt"] }
  let error_for_error () : impl_block =
    { source = "code-mode-runtime/src/session_runtime/types.rs"; kind = Trait; trait_name = "std::error::Error"; self_type = "Error"; where_clause = "";
      attributes = []; header = "impl std::error::Error for Error"; members = [] }
  let all = [
    impl_cell_id (); display_for_cell_id (); impl_observe_mode (); from_for_observation ();
    display_for_error (); error_for_error ();
  ]
end

module CodeModeRuntimeSrcUiEngine = struct
  let impl_engine () : impl_block =
    { source = "code-mode-runtime/src/ui/engine.rs"; kind = Inherent; trait_name = ""; self_type = "Engine"; where_clause = "";
      attributes = []; header = "impl Engine"; members = ["pub(super) fn new"; "pub(super) fn handle"; "pub(super) fn turn"; "pub(super) fn load"; "pub(super) fn dispatch"] }
  let drop_for_engine () : impl_block =
    { source = "code-mode-runtime/src/ui/engine.rs"; kind = Trait; trait_name = "Drop"; self_type = "Engine"; where_clause = "";
      attributes = []; header = "impl Drop for Engine"; members = ["fn drop"] }
  let all = [
    impl_engine (); drop_for_engine ();
  ]
end

module CodeModeRuntimeSrcUiTransport = struct
  let impl_instance () : impl_block =
    { source = "code-mode-runtime/src/ui/transport.rs"; kind = Inherent; trait_name = ""; self_type = "Instance"; where_clause = "";
      attributes = []; header = "impl Instance"; members = ["pub(super) fn new"] }
  let drop_for_instance () : impl_block =
    { source = "code-mode-runtime/src/ui/transport.rs"; kind = Trait; trait_name = "Drop"; self_type = "Instance"; where_clause = "";
      attributes = []; header = "impl Drop for Instance"; members = ["fn drop"] }
  let impl_transport () : impl_block =
    { source = "code-mode-runtime/src/ui/transport.rs"; kind = Inherent; trait_name = ""; self_type = "Transport"; where_clause = "";
      attributes = []; header = "impl Transport"; members = ["pub(super) fn ensure_open"; "pub(super) fn write"] }
  let all = [
    impl_instance (); drop_for_instance (); impl_transport ();
  ]
end

module CodeModeRuntimeSrcUiWatchdog = struct
  let impl_isolate_execution_watchdog () : impl_block =
    { source = "code-mode-runtime/src/ui/watchdog.rs"; kind = Inherent; trait_name = ""; self_type = "IsolateExecutionWatchdog"; where_clause = "";
      attributes = []; header = "impl IsolateExecutionWatchdog"; members = ["pub(super) fn new"; "pub(super) fn arm"; "pub(super) fn disarm"; "fn disarm_with"] }
  let impl_observer () : impl_block =
    { source = "code-mode-runtime/src/ui/watchdog.rs"; kind = Inherent; trait_name = ""; self_type = "Observer"; where_clause = "";
      attributes = []; header = "impl Observer"; members = ["pub(super) fn cancel"] }
  let drop_for_isolate_execution_watchdog () : impl_block =
    { source = "code-mode-runtime/src/ui/watchdog.rs"; kind = Trait; trait_name = "Drop"; self_type = "IsolateExecutionWatchdog"; where_clause = "";
      attributes = []; header = "impl Drop for IsolateExecutionWatchdog"; members = ["fn drop"] }
  let all = [
    impl_isolate_execution_watchdog (); impl_observer (); drop_for_isolate_execution_watchdog ();
  ]
end

module CodeModeRuntimeTestsToolPreloads = struct
  let code_mode_session_delegate_for_recording_delegate () : impl_block =
    { source = "code-mode-runtime/tests/tool_preloads.rs"; kind = Trait; trait_name = "CodeModeSessionDelegate"; self_type = "RecordingDelegate"; where_clause = "";
      attributes = []; header = "impl CodeModeSessionDelegate for RecordingDelegate"; members = ["fn invoke_tool"; "fn notify"; "fn cell_closed"] }
  let all = [
    code_mode_session_delegate_for_recording_delegate ();
  ]
end

module ShellCommandSrcShellDetect = struct
  let impl_shell_type () : impl_block =
    { source = "shell-command/src/shell_detect.rs"; kind = Inherent; trait_name = ""; self_type = "ShellType"; where_clause = "";
      attributes = []; header = "impl ShellType"; members = ["pub fn name"] }
  let impl_detected_shell () : impl_block =
    { source = "shell-command/src/shell_detect.rs"; kind = Inherent; trait_name = ""; self_type = "DetectedShell"; where_clause = "";
      attributes = []; header = "impl DetectedShell"; members = ["pub fn name"] }
  let all = [
    impl_shell_type (); impl_detected_shell ();
  ]
end

module ShellCommandSrcShellSnapshotCapture = struct
  let impl_captured_snapshot () : impl_block =
    { source = "shell-command/src/shell_snapshot_capture.rs"; kind = Inherent; trait_name = ""; self_type = "CapturedSnapshot<'a>"; where_clause = "";
      attributes = []; header = "impl<'a> CapturedSnapshot<'a>"; members = ["pub fn parse"] }
  let all = [
    impl_captured_snapshot ();
  ]
end

module ShellCommandSrcShellSnapshotLiterals = struct
  let impl_quoting () : impl_block =
    { source = "shell-command/src/shell_snapshot_literals.rs"; kind = Inherent; trait_name = ""; self_type = "Quoting"; where_clause = "";
      attributes = []; header = "impl Quoting"; members = ["fn deferred_modes"] }
  let impl_zsh_byte_modifiers () : impl_block =
    { source = "shell-command/src/shell_snapshot_literals.rs"; kind = Inherent; trait_name = ""; self_type = "ZshByteModifiers"; where_clause = "";
      attributes = []; header = "impl ZshByteModifiers"; members = ["fn apply"] }
  let all = [
    impl_quoting (); impl_zsh_byte_modifiers ();
  ]
end

module ShellCommandSrcShellSnapshotRender = struct
  let impl_captured_snapshot () : impl_block =
    { source = "shell-command/src/shell_snapshot_render.rs"; kind = Inherent; trait_name = ""; self_type = "CapturedSnapshot<'_>"; where_clause = "";
      attributes = []; header = "impl CapturedSnapshot<'_>"; members = ["pub fn render_state"; "pub fn render_script"] }
  let impl_value () : impl_block =
    { source = "shell-command/src/shell_snapshot_render.rs"; kind = Inherent; trait_name = ""; self_type = "Value"; where_clause = "";
      attributes = []; header = "impl Value"; members = ["fn render"] }
  let all = [
    impl_captured_snapshot (); impl_value ();
  ]
end

module ShellCommandSrcCommandSafetyIsDangerousCommand = struct
  let impl_dangerous_command_platform () : impl_block =
    { source = "shell-command/src/command_safety/is_dangerous_command.rs"; kind = Inherent; trait_name = ""; self_type = "DangerousCommandPlatform"; where_clause = "";
      attributes = []; header = "impl DangerousCommandPlatform"; members = ["pub fn host"] }
  let all = [
    impl_dangerous_command_platform ();
  ]
end

module ShellCommandSrcCommandSafetyPowershellParser = struct
  let impl_powershell_parser_process () : impl_block =
    { source = "shell-command/src/command_safety/powershell_parser.rs"; kind = Inherent; trait_name = ""; self_type = "PowershellParserProcess"; where_clause = "";
      attributes = []; header = "impl PowershellParserProcess"; members = ["fn spawn"; "fn parse"] }
  let drop_for_powershell_parser_process () : impl_block =
    { source = "shell-command/src/command_safety/powershell_parser.rs"; kind = Trait; trait_name = "Drop"; self_type = "PowershellParserProcess"; where_clause = "";
      attributes = []; header = "impl Drop for PowershellParserProcess"; members = ["fn drop"] }
  let impl_powershell_parser_response () : impl_block =
    { source = "shell-command/src/command_safety/powershell_parser.rs"; kind = Inherent; trait_name = ""; self_type = "PowershellParserResponse"; where_clause = "";
      attributes = []; header = "impl PowershellParserResponse"; members = ["fn into_outcome"] }
  let all = [
    impl_powershell_parser_process (); drop_for_powershell_parser_process (); impl_powershell_parser_response ();
  ]
end

module ExecpolicySrcError = struct
  let impl_error () : impl_block =
    { source = "execpolicy/src/error.rs"; kind = Inherent; trait_name = ""; self_type = "Error"; where_clause = "";
      attributes = []; header = "impl Error"; members = ["pub fn location"] }
  let all = [
    impl_error ();
  ]
end

module ExecpolicySrcExecpolicycheck = struct
  let impl_exec_policy_check_command () : impl_block =
    { source = "execpolicy/src/execpolicycheck.rs"; kind = Inherent; trait_name = ""; self_type = "ExecPolicyCheckCommand"; where_clause = "";
      attributes = []; header = "impl ExecPolicyCheckCommand"; members = ["pub fn run"] }
  let all = [
    impl_exec_policy_check_command ();
  ]
end

module ExecpolicySrcParser = struct
  let default_for_policy_parser () : impl_block =
    { source = "execpolicy/src/parser.rs"; kind = Trait; trait_name = "Default"; self_type = "PolicyParser"; where_clause = "";
      attributes = []; header = "impl Default for PolicyParser"; members = ["fn default"] }
  let impl_policy_parser () : impl_block =
    { source = "execpolicy/src/parser.rs"; kind = Inherent; trait_name = ""; self_type = "PolicyParser"; where_clause = "";
      attributes = []; header = "impl PolicyParser"; members = ["pub fn new"; "pub fn parse"; "pub fn build"] }
  let impl_policy_builder () : impl_block =
    { source = "execpolicy/src/parser.rs"; kind = Inherent; trait_name = ""; self_type = "PolicyBuilder"; where_clause = "";
      attributes = []; header = "impl PolicyBuilder"; members = ["fn new"; "fn add_rule"; "fn add_network_rule"; "fn add_host_executable"; "fn add_pending_example_validation"; "fn validate_pending_examples_from"; "fn build"] }
  let all = [
    default_for_policy_parser (); impl_policy_parser (); impl_policy_builder ();
  ]
end

module GitUtilsSrcBaseline = struct
  let impl_git_baseline_change_status () : impl_block =
    { source = "git-utils/src/baseline.rs"; kind = Inherent; trait_name = ""; self_type = "GitBaselineChangeStatus"; where_clause = "";
      attributes = []; header = "impl GitBaselineChangeStatus"; members = ["pub fn label"] }
  let impl_git_baseline_diff () : impl_block =
    { source = "git-utils/src/baseline.rs"; kind = Inherent; trait_name = ""; self_type = "GitBaselineDiff"; where_clause = "";
      attributes = []; header = "impl GitBaselineDiff"; members = ["pub fn has_changes"] }
  let all = [
    impl_git_baseline_change_status (); impl_git_baseline_diff ();
  ]
end

module GitUtilsSrcDiffTests = struct
  let impl_gated_git () : impl_block =
    { source = "git-utils/src/diff_tests.rs"; kind = Inherent; trait_name = ""; self_type = "GatedGit"; where_clause = "";
      attributes = ["#[cfg(target_os = \"linux\")]"]; header = "impl GatedGit"; members = ["fn new"; "async fn ready"; "fn children"; "fn release"] }
  let drop_for_gated_git () : impl_block =
    { source = "git-utils/src/diff_tests.rs"; kind = Trait; trait_name = "Drop"; self_type = "GatedGit"; where_clause = "";
      attributes = ["#[cfg(target_os = \"linux\")]"]; header = "impl Drop for GatedGit"; members = ["fn drop"] }
  let all = [
    impl_gated_git (); drop_for_gated_git ();
  ]
end

module GitUtilsSrcFsmonitor = struct
  let impl_fsmonitor_override () : impl_block =
    { source = "git-utils/src/fsmonitor.rs"; kind = Inherent; trait_name = ""; self_type = "FsmonitorOverride"; where_clause = "";
      attributes = []; header = "impl FsmonitorOverride"; members = ["pub const fn git_config_arg"] }
  let all = [
    impl_fsmonitor_override ();
  ]
end

module GitUtilsSrcFsmonitorTests = struct
  let fsmonitor_probe_runner_for_fake_runner () : impl_block =
    { source = "git-utils/src/fsmonitor_tests.rs"; kind = Trait; trait_name = "FsmonitorProbeRunner"; self_type = "FakeRunner"; where_clause = "";
      attributes = []; header = "impl FsmonitorProbeRunner for FakeRunner"; members = ["fn run_probe"] }
  let all = [
    fsmonitor_probe_runner_for_fake_runner ();
  ]
end

module GitUtilsSrcGitProcess = struct
  let drop_for_kill_git_process_tree_on_drop () : impl_block =
    { source = "git-utils/src/git_process.rs"; kind = Trait; trait_name = "Drop"; self_type = "KillGitProcessTreeOnDrop"; where_clause = "";
      attributes = ["#[cfg(unix)]"]; header = "impl Drop for KillGitProcessTreeOnDrop"; members = ["fn drop"] }
  let all = [
    drop_for_kill_git_process_tree_on_drop ();
  ]
end

module GitUtilsSrcInfo = struct
  let fsmonitor_probe_runner_for_local_fsmonitor_probe_runner () : impl_block =
    { source = "git-utils/src/info.rs"; kind = Trait; trait_name = "crate::FsmonitorProbeRunner"; self_type = "LocalFsmonitorProbeRunner<'_>"; where_clause = "";
      attributes = []; header = "impl crate::FsmonitorProbeRunner for LocalFsmonitorProbeRunner<'_>"; members = ["async fn run_probe"] }
  let all = [
    fsmonitor_probe_runner_for_local_fsmonitor_probe_runner ();
  ]
end

module GitUtilsSrcTrust = struct
  let impl_trust_path () : impl_block =
    { source = "git-utils/src/trust.rs"; kind = Inherent; trait_name = ""; self_type = "TrustPath"; where_clause = "";
      attributes = []; header = "impl TrustPath"; members = ["fn uri"; "fn parent"; "fn join"] }
  let all = [
    impl_trust_path ();
  ]
end

module ExtGoalSrcAccounting = struct
  let impl_goal_accounting_state () : impl_block =
    { source = "ext/goal/src/accounting.rs"; kind = Inherent; trait_name = ""; self_type = "GoalAccountingState"; where_clause = "";
      attributes = []; header = "impl GoalAccountingState";
      members = [
        "pub(crate) fn start_turn"; "pub(crate) fn current_turn_id"; "pub(crate) fn interrupted_turn_id"; "pub(crate) fn record_tool_outcome"; "pub(crate) fn execution_failure_goal";
        "pub(crate) fn record_item"; "pub(crate) fn mark_goal_continuation"; "pub(crate) fn reset_empty_responses"; "pub(crate) fn empty_response_goal"; "pub(crate) async fn progress_accounting_permit";
        "pub(crate) async fn turn_start_permit"; "pub(crate) fn current_active_goal_id_for_turn"; "pub(crate) fn record_token_usage"; "pub(crate) fn record_descendant_token_usage";
        "pub(crate) fn mark_turn_goal_active"; "pub(crate) fn mark_current_turn_goal_active"; "pub(crate) fn mark_idle_goal_active"; "pub(crate) fn clear_current_turn_goal";
        "pub(crate) fn clear_active_goal"; "pub(crate) fn progress_snapshot"; "pub(crate) fn idle_progress_snapshot"; "pub(crate) fn mark_progress_accounted_for_status";
        "pub(crate) fn interrupt_turn"; "pub(crate) fn finish_turn"; "pub(crate) fn mark_idle_progress_accounted_for_status"; "pub(crate) fn reset_idle_progress_baseline_and_clear_active_goal";
        "pub(crate) fn mark_budget_limit_reported_if_new"; "fn inner";
      ] }
  let default_for_goal_accounting_state () : impl_block =
    { source = "ext/goal/src/accounting.rs"; kind = Trait; trait_name = "Default"; self_type = "GoalAccountingState"; where_clause = "";
      attributes = []; header = "impl Default for GoalAccountingState"; members = ["fn default"] }
  let default_for_goal_accounting_inner () : impl_block =
    { source = "ext/goal/src/accounting.rs"; kind = Trait; trait_name = "Default"; self_type = "GoalAccountingInner"; where_clause = "";
      attributes = []; header = "impl Default for GoalAccountingInner"; members = ["fn default"] }
  let impl_goal_accounting_inner () : impl_block =
    { source = "ext/goal/src/accounting.rs"; kind = Inherent; trait_name = ""; self_type = "GoalAccountingInner"; where_clause = "";
      attributes = []; header = "impl GoalAccountingInner"; members = ["fn thread_unflushed_token_delta"] }
  let impl_goal_turn_accounting () : impl_block =
    { source = "ext/goal/src/accounting.rs"; kind = Inherent; trait_name = ""; self_type = "GoalTurnAccounting"; where_clause = "";
      attributes = []; header = "impl GoalTurnAccounting"; members = ["fn new"; "fn active_goal_id"; "fn reset_baseline_to_current"; "fn token_delta_since_last_accounting"] }
  let impl_goal_wall_clock_accounting () : impl_block =
    { source = "ext/goal/src/accounting.rs"; kind = Inherent; trait_name = ""; self_type = "GoalWallClockAccounting"; where_clause = "";
      attributes = []; header = "impl GoalWallClockAccounting"; members = ["fn new"; "fn time_delta_since_last_accounting"; "fn mark_accounted"; "fn reset_baseline"; "fn mark_active_goal"; "fn clear_active_goal"] }
  let all = [
    impl_goal_accounting_state (); default_for_goal_accounting_state (); default_for_goal_accounting_inner (); impl_goal_accounting_inner ();
    impl_goal_turn_accounting (); impl_goal_wall_clock_accounting ();
  ]
end

module ExtGoalSrcAnalytics = struct
  let impl_goal_analytics () : impl_block =
    { source = "ext/goal/src/analytics.rs"; kind = Inherent; trait_name = ""; self_type = "GoalAnalytics"; where_clause = "";
      attributes = []; header = "impl GoalAnalytics"; members = ["pub(crate) fn new"; "pub(crate) fn created"; "pub(crate) fn usage_accounted"; "pub(crate) fn status_changed"; "pub(crate) fn cleared"; "fn track"] }
  let all = [
    impl_goal_analytics ();
  ]
end

module ExtGoalSrcApi = struct
  let display_for_goal_service_error () : impl_block =
    { source = "ext/goal/src/api.rs"; kind = Trait; trait_name = "fmt::Display"; self_type = "GoalServiceError"; where_clause = "";
      attributes = []; header = "impl fmt::Display for GoalServiceError"; members = ["fn fmt"] }
  let error_for_goal_service_error () : impl_block =
    { source = "ext/goal/src/api.rs"; kind = Trait; trait_name = "std::error::Error"; self_type = "GoalServiceError"; where_clause = "";
      attributes = []; header = "impl std::error::Error for GoalServiceError"; members = [] }
  let impl_goal_set_outcome () : impl_block =
    { source = "ext/goal/src/api.rs"; kind = Inherent; trait_name = ""; self_type = "GoalSetOutcome"; where_clause = "";
      attributes = []; header = "impl GoalSetOutcome"; members = ["pub fn thread_goal_updated_item"; "pub async fn apply_runtime_effects"] }
  let impl_goal_service () : impl_block =
    { source = "ext/goal/src/api.rs"; kind = Inherent; trait_name = ""; self_type = "GoalService"; where_clause = "";
      attributes = []; header = "impl GoalService";
      members = [
        "pub fn new"; "pub async fn restore_thread_runtime_after_resume"; "pub async fn flush_thread_goal_progress_for_fork"; "pub async fn get_thread_goal"; "pub async fn set_thread_goal";
        "pub async fn clear_thread_goal"; "pub(crate) fn register_runtime"; "pub(crate) fn unregister_runtime"; "pub(crate) fn runtime_for_thread"; "fn runtimes";
      ] }
  let all = [
    display_for_goal_service_error (); error_for_goal_service_error (); impl_goal_set_outcome (); impl_goal_service ();
  ]
end

module ExtGoalSrcEvents = struct
  let impl_goal_event_emitter () : impl_block =
    { source = "ext/goal/src/events.rs"; kind = Inherent; trait_name = ""; self_type = "GoalEventEmitter"; where_clause = "";
      attributes = []; header = "impl GoalEventEmitter"; members = ["pub(crate) fn new"; "pub(crate) fn thread_goal_updated"] }
  let all = [
    impl_goal_event_emitter ();
  ]
end

module ExtGoalSrcExtension = struct
  let debug_for_goal_extension () : impl_block =
    { source = "ext/goal/src/extension.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "GoalExtension<C>"; where_clause = "";
      attributes = []; header = "impl<C> std::fmt::Debug for GoalExtension<C>"; members = ["fn fmt"] }
  let impl_goal_extension () : impl_block =
    { source = "ext/goal/src/extension.rs"; kind = Inherent; trait_name = ""; self_type = "GoalExtension<C>"; where_clause = "";
      attributes = []; header = "impl<C> GoalExtension<C>"; members = ["pub(crate) fn new_with_host_capabilities"] }
  let thread_lifecycle_contributor_for_goal_extension () : impl_block =
    { source = "ext/goal/src/extension.rs"; kind = Trait; trait_name = "ThreadLifecycleContributor<C>"; self_type = "GoalExtension<C>"; where_clause = "where C: Send + Sync + 'static,";
      attributes = []; header = "impl<C> ThreadLifecycleContributor<C> for GoalExtension<C> where C: Send + Sync + 'static,"; members = ["fn on_thread_start"; "fn on_thread_resume"; "fn on_thread_idle"; "fn on_thread_stop"] }
  let config_contributor_for_goal_extension () : impl_block =
    { source = "ext/goal/src/extension.rs"; kind = Trait; trait_name = "ConfigContributor<C>"; self_type = "GoalExtension<C>"; where_clause = "where C: Send + Sync + 'static,";
      attributes = []; header = "impl<C> ConfigContributor<C> for GoalExtension<C> where C: Send + Sync + 'static,"; members = ["fn on_config_changed"] }
  let turn_lifecycle_contributor_for_goal_extension () : impl_block =
    { source = "ext/goal/src/extension.rs"; kind = Trait; trait_name = "TurnLifecycleContributor"; self_type = "GoalExtension<C>"; where_clause = "where C: Send + Sync + 'static,";
      attributes = []; header = "impl<C> TurnLifecycleContributor for GoalExtension<C> where C: Send + Sync + 'static,"; members = ["fn on_turn_start"; "fn on_item_completed"; "fn on_turn_stop"; "fn on_turn_abort"; "fn on_turn_error"] }
  let token_usage_contributor_for_goal_extension () : impl_block =
    { source = "ext/goal/src/extension.rs"; kind = Trait; trait_name = "TokenUsageContributor"; self_type = "GoalExtension<C>"; where_clause = "where C: Send + Sync + 'static,";
      attributes = []; header = "impl<C> TokenUsageContributor for GoalExtension<C> where C: Send + Sync + 'static,"; members = ["fn on_token_usage"] }
  let tool_lifecycle_contributor_for_goal_extension () : impl_block =
    { source = "ext/goal/src/extension.rs"; kind = Trait; trait_name = "ToolLifecycleContributor"; self_type = "GoalExtension<C>"; where_clause = "where C: Send + Sync + 'static,";
      attributes = []; header = "impl<C> ToolLifecycleContributor for GoalExtension<C> where C: Send + Sync + 'static,"; members = ["fn on_tool_finish"] }
  let tool_contributor_for_goal_extension () : impl_block =
    { source = "ext/goal/src/extension.rs"; kind = Trait; trait_name = "ToolContributor"; self_type = "GoalExtension<C>"; where_clause = "where C: Send + Sync + 'static,";
      attributes = []; header = "impl<C> ToolContributor for GoalExtension<C> where C: Send + Sync + 'static,"; members = ["fn tools_for_step"] }
  let all = [
    debug_for_goal_extension (); impl_goal_extension (); thread_lifecycle_contributor_for_goal_extension (); config_contributor_for_goal_extension ();
    turn_lifecycle_contributor_for_goal_extension (); token_usage_contributor_for_goal_extension (); tool_lifecycle_contributor_for_goal_extension (); tool_contributor_for_goal_extension ();
  ]
end

module ExtGoalSrcMetrics = struct
  let impl_goal_metrics () : impl_block =
    { source = "ext/goal/src/metrics.rs"; kind = Inherent; trait_name = ""; self_type = "GoalMetrics"; where_clause = "";
      attributes = []; header = "impl GoalMetrics";
      members = [
        "pub(crate) fn new"; "pub(crate) fn record_tool_created"; "pub(crate) async fn record_external_created"; "fn record_created"; "pub(crate) fn record_resumed";
        "pub(crate) fn record_resumed_if_status_changed"; "pub(crate) fn record_terminal_if_status_changed";
      ] }
  let all = [
    impl_goal_metrics ();
  ]
end

module ExtGoalSrcRuntime = struct
  let from_for_previous_goal_snapshot () : impl_block =
    { source = "ext/goal/src/runtime.rs"; kind = Trait; trait_name = "From<&codex_state::ThreadGoal>"; self_type = "PreviousGoalSnapshot"; where_clause = "";
      attributes = []; header = "impl From<&codex_state::ThreadGoal> for PreviousGoalSnapshot"; members = ["fn from"] }
  let debug_for_goal_runtime_handle () : impl_block =
    { source = "ext/goal/src/runtime.rs"; kind = Trait; trait_name = "std::fmt::Debug"; self_type = "GoalRuntimeHandle"; where_clause = "";
      attributes = []; header = "impl std::fmt::Debug for GoalRuntimeHandle"; members = ["fn fmt"] }
  let impl_goal_runtime_handle () : impl_block =
    { source = "ext/goal/src/runtime.rs"; kind = Inherent; trait_name = ""; self_type = "GoalRuntimeHandle"; where_clause = "";
      attributes = []; header = "impl GoalRuntimeHandle";
      members = [
        "pub(crate) fn new"; "pub(crate) fn set_enabled"; "pub(crate) fn is_enabled"; "pub(crate) fn tools_visible"; "pub(crate) fn tools_available"; "pub(crate) fn thread_id";
        "pub(crate) fn accounting_state"; "pub(crate) fn root_accounting_state"; "pub(crate) async fn live_thread"; "pub(crate) async fn clear_pending_turn_start_options";
        "pub(crate) async fn goal_state_permit"; "pub async fn prepare_external_goal_mutation"; "pub async fn apply_external_goal_set"; "pub async fn apply_external_goal_clear";
        "pub async fn usage_limit_active_goal_for_turn"; "pub(crate) async fn stop_active_goal_for_turn"; "pub async fn restore_after_resume"; "pub(crate) async fn continue_if_idle";
        "pub(crate) async fn inject_active_turn_steering"; "pub(crate) async fn account_active_goal_progress"; "async fn account_idle_goal_progress"; "async fn current_goal_status_for_metrics";
      ] }
  let all = [
    from_for_previous_goal_snapshot (); debug_for_goal_runtime_handle (); impl_goal_runtime_handle ();
  ]
end

module ExtGoalSrcTool = struct
  let impl_goal_tool_executor () : impl_block =
    { source = "ext/goal/src/tool.rs"; kind = Inherent; trait_name = ""; self_type = "GoalToolExecutor"; where_clause = "";
      attributes = []; header = "impl GoalToolExecutor"; members = ["pub(crate) fn get"; "pub(crate) fn create"; "pub(crate) fn update"] }
  let tool_executor_for_goal_tool_executor () : impl_block =
    { source = "ext/goal/src/tool.rs"; kind = Trait; trait_name = "ToolExecutor"; self_type = "GoalToolExecutor"; where_clause = "";
      attributes = []; header = "impl ToolExecutor for GoalToolExecutor"; members = ["fn exposure"; "fn tool_name"; "fn supports_parallel_tool_calls"; "fn spec"; "fn handle"] }
  let impl_goal_tool_executor_2 () : impl_block =
    { source = "ext/goal/src/tool.rs"; kind = Inherent; trait_name = ""; self_type = "GoalToolExecutor"; where_clause = "";
      attributes = []; header = "impl GoalToolExecutor";
      members = [
        "async fn handle_get"; "async fn handle_create"; "async fn handle_update"; "fn emit_goal_updated_from_tool_call"; "async fn account_active_goal_progress";
        "async fn current_goal_status_for_metrics";
      ] }
  let impl_goal_tool_response () : impl_block =
    { source = "ext/goal/src/tool.rs"; kind = Inherent; trait_name = ""; self_type = "GoalToolResponse"; where_clause = "";
      attributes = []; header = "impl GoalToolResponse"; members = ["fn new"] }
  let all = [
    impl_goal_tool_executor (); tool_executor_for_goal_tool_executor (); impl_goal_tool_executor_2 (); impl_goal_tool_response ();
  ]
end

module ExtGoalTestsGoalExtensionBackend = struct
  let impl_goal_extension_harness () : impl_block =
    { source = "ext/goal/tests/goal_extension_backend.rs"; kind = Inherent; trait_name = ""; self_type = "GoalExtensionHarness"; where_clause = "";
      attributes = []; header = "impl GoalExtensionHarness";
      members = [
        "async fn new"; "async fn spawn_child"; "async fn spawn_child_with_source"; "fn tools"; "async fn start_turn"; "async fn start_turn_with_mode"; "async fn stop_turn";
        "async fn record_token_usage"; "async fn record_token_usage_with_last"; "async fn resume_thread"; "async fn stop_thread"; "async fn notify_tool_finish";
        "async fn notify_tool_finish_with_outcome"; "async fn notify_turn_error"; "fn runtime_handle";
      ] }
  let impl_recording_event_sink () : impl_block =
    { source = "ext/goal/tests/goal_extension_backend.rs"; kind = Inherent; trait_name = ""; self_type = "RecordingEventSink"; where_clause = "";
      attributes = []; header = "impl RecordingEventSink"; members = ["fn goal_events"; "fn clear"; "fn events"] }
  let extension_event_sink_for_recording_event_sink () : impl_block =
    { source = "ext/goal/tests/goal_extension_backend.rs"; kind = Trait; trait_name = "ExtensionEventSink"; self_type = "RecordingEventSink"; where_clause = "";
      attributes = []; header = "impl ExtensionEventSink for RecordingEventSink"; members = ["fn emit"; "fn emit_warning"] }
  let all = [
    impl_goal_extension_harness (); impl_recording_event_sink (); extension_event_sink_for_recording_event_sink ();
  ]
end

let all_impls =
  List.concat [
    ToolsSrcCodeMode.all; ToolsSrcFunctionsNamespaceFunctionPrefixes.all; ToolsSrcIndirectNamespacePrefixes.all; ToolsSrcOutputSchema.all;
    ToolsSrcToolCall.all; ToolsSrcToolConfig.all; ToolsSrcToolDefinition.all; ToolsSrcToolDiscovery.all;
    ToolsSrcToolExecutor.all; ToolsSrcToolOutput.all; ToolsSrcToolPayload.all; ToolsSrcToolSearch.all;
    ToolsSrcToolSpec.all; ToolsSrcJsonSchemaTypes.all; ApplyPatchSrcInvocation.all; ApplyPatchSrcLib.all;
    ApplyPatchSrcParser.all; ApplyPatchSrcStreamingParser.all; ApplyPatchSrcTextFile.all; FileSystemSrcEnvironmentAccessor.all;
    FileSystemSrcLib.all; FileSystemSrcLocalLogs.all; FileSearchSrcLib.all; FileSearchSrcLibTests.all;
    FileSearchSrcMain.all; FileSearchSrcSnapshot.all; FileWatcherSrcLib.all; ExecServerProtocolSrcCapabilities.all;
    ExecServerProtocolSrcProcessId.all; ExecServerProtocolSrcProtocol.all; ExecServerProtocolSrcRpc.all; CodeModeSrcDisabled.all;
    CodeModeSrcToolCatalog.all; CodeModeSrcGrpcSessionCallbacks.all; CodeModeSrcGrpcSessionDeadline.all; CodeModeSrcGrpcSessionGeneration.all;
    CodeModeSrcGrpcSessionGenerationTests.all; CodeModeSrcGrpcSessionMod.all; CodeModeSrcGrpcSessionOperations.all; CodeModeSrcGrpcSessionReconnect.all;
    CodeModeSrcGrpcSessionState.all; CodeModeSrcGrpcSessionTransport.all; CodeModeHostSrcGrpcStdio.all; CodeModeHostSrcLib.all;
    CodeModeHostSrcProcessMetrics.all; CodeModeHostSrcGrpcDelegate.all; CodeModeHostSrcGrpcEvents.all; CodeModeHostSrcGrpcMod.all;
    CodeModeHostSrcGrpcRouting.all; CodeModeHostSrcGrpcSession.all; CodeModeHostSrcGrpcWaits.all; CodeModeHostTestsCapacity.all;
    CodeModeHostTestsGrpc.all; CodeModeHostTestsGrpcNotifications.all; CodeModeHostTestsSettled.all; CodeModeHostTestsStdio.all;
    CodeModeHostTestsSupportHost.all; CodeModeHostTestsSupportLargeToolDelegate.all; CodeModeHostTestsSupportRecordingDelegate.all; CodeModeProtocolSrcJsonSchemaTypes.all;
    CodeModeProtocolSrcRuntime.all; CodeModeProtocolSrcSession.all; CodeModeProtocolSrcSharedCatalog.all; CodeModeProtocolSrcJsonSchemaTypesTypeExpression.all;
    CodeModeRuntimeSrcService.all; CodeModeRuntimeSrcServiceContractTests.all; CodeModeRuntimeSrcServiceTests.all; CodeModeRuntimeSrcV8Init.all;
    CodeModeRuntimeSrcCellActorCallbacksTests.all; CodeModeRuntimeSrcCellActorMod.all; CodeModeRuntimeSrcCellActorTests.all; CodeModeRuntimeSrcCellActorTypes.all;
    CodeModeRuntimeSrcOutputMod.all; CodeModeRuntimeSrcOutputOutputCollection.all; CodeModeRuntimeSrcRuntimeEventChannel.all; CodeModeRuntimeSrcRuntimeMcpResult.all;
    CodeModeRuntimeSrcSessionRuntimeMod.all; CodeModeRuntimeSrcSessionRuntimeTests.all; CodeModeRuntimeSrcSessionRuntimeTypes.all; CodeModeRuntimeSrcUiEngine.all;
    CodeModeRuntimeSrcUiTransport.all; CodeModeRuntimeSrcUiWatchdog.all; CodeModeRuntimeTestsToolPreloads.all; ShellCommandSrcShellDetect.all;
    ShellCommandSrcShellSnapshotCapture.all; ShellCommandSrcShellSnapshotLiterals.all; ShellCommandSrcShellSnapshotRender.all; ShellCommandSrcCommandSafetyIsDangerousCommand.all;
    ShellCommandSrcCommandSafetyPowershellParser.all; ExecpolicySrcError.all; ExecpolicySrcExecpolicycheck.all; ExecpolicySrcParser.all;
    GitUtilsSrcBaseline.all; GitUtilsSrcDiffTests.all; GitUtilsSrcFsmonitor.all; GitUtilsSrcFsmonitorTests.all;
    GitUtilsSrcGitProcess.all; GitUtilsSrcInfo.all; GitUtilsSrcTrust.all; ExtGoalSrcAccounting.all;
    ExtGoalSrcAnalytics.all; ExtGoalSrcApi.all; ExtGoalSrcEvents.all; ExtGoalSrcExtension.all;
    ExtGoalSrcMetrics.all; ExtGoalSrcRuntime.all; ExtGoalSrcTool.all; ExtGoalTestsGoalExtensionBackend.all;
  ]
let total_members = total_members_of all_impls
