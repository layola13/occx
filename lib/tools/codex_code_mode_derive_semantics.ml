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
   module bodies the code-mode x4 share (97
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
let bodied_occurrences = 97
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


module CodeModeSrcDisabled = struct
  let derive_disabled_code_mode_session_provider () : derive_decl =
    { source = "code-mode/src/disabled.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub struct DisabledCodeModeSessionProvider;" }
  let all = [
    derive_disabled_code_mode_session_provider ();
  ]
end

module CodeModeSrcToolCatalog = struct
  let derive_catalog () : derive_decl =
    { source = "code-mode/src/tool_catalog.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct Catalog {" }
  let all = [
    derive_catalog ();
  ]
end

module CodeModeSrcGrpcSessionDeadline = struct
  let derive_grpc_session_open_error () : derive_decl =
    { source = "code-mode/src/grpc_session/deadline.rs";
      header = "#[derive(Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum GrpcSessionOpenError {" }
  let all = [
    derive_grpc_session_open_error ();
  ]
end

module CodeModeSrcGrpcSessionGenerationTests = struct
  let derive_recording_delegate () : derive_decl =
    { source = "code-mode/src/grpc_session/generation_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RecordingDelegate {" }
  let all = [
    derive_recording_delegate ();
  ]
end

module CodeModeSrcGrpcSessionMod = struct
  let derive_grpc_call_kind () : derive_decl =
    { source = "code-mode/src/grpc_session/mod.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum GrpcCallKind {" }
  let derive_grpc_code_mode_session_provider () : derive_decl =
    { source = "code-mode/src/grpc_session/mod.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct GrpcCodeModeSessionProvider {" }
  let all = [
    derive_grpc_call_kind (); derive_grpc_code_mode_session_provider ();
  ]
end

module CodeModeSrcGrpcSessionReconnect = struct
  let derive_session_binding () : derive_decl =
    { source = "code-mode/src/grpc_session/reconnect.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct SessionBinding {" }
  let all = [
    derive_session_binding ();
  ]
end

module CodeModeSrcGrpcSessionState = struct
  let derive_recent_ids () : derive_decl =
    { source = "code-mode/src/grpc_session/state.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RecentIds {" }
  let derive_session_state () : derive_decl =
    { source = "code-mode/src/grpc_session/state.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(super) struct SessionState {" }
  let all = [
    derive_recent_ids (); derive_session_state ();
  ]
end

module CodeModeHostSrcMain = struct
  let derive_cli () : derive_decl =
    { source = "code-mode-host/src/main.rs";
      header = "#[derive(Debug, Parser)]"; condition = "";
      traits = ["Debug"; "Parser"]; owner_kind = "struct";
      owner = "struct Cli {" }
  let all = [
    derive_cli ();
  ]
end

module CodeModeHostSrcTransport = struct
  let derive_listen_transport () : derive_decl =
    { source = "code-mode-host/src/transport.rs";
      header = "#[derive(Debug, Clone, Eq, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "enum ListenTransport {" }
  let all = [
    derive_listen_transport ();
  ]
end

module CodeModeHostSrcGrpcEvents = struct
  let derive_event_sender () : derive_decl =
    { source = "code-mode-host/src/grpc/events.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(super) struct EventSender {" }
  let all = [
    derive_event_sender ();
  ]
end

module CodeModeHostSrcGrpcMod = struct
  let derive_grpc_code_mode_host () : derive_decl =
    { source = "code-mode-host/src/grpc/mod.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub struct GrpcCodeModeHost {" }
  let all = [
    derive_grpc_code_mode_host ();
  ]
end

module CodeModeHostSrcGrpcSession = struct
  let derive_session_state () : derive_decl =
    { source = "code-mode-host/src/grpc/session.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(super) struct SessionState {" }
  let derive_bounded_ids () : derive_decl =
    { source = "code-mode-host/src/grpc/session.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(super) struct BoundedIds<T = String> {" }
  let all = [
    derive_session_state (); derive_bounded_ids ();
  ]
end

module CodeModeHostTestsSettled = struct
  let derive_slow_delegate () : derive_decl =
    { source = "code-mode-host/tests/settled.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct SlowDelegate {" }
  let all = [
    derive_slow_delegate ();
  ]
end

module CodeModeHostTestsStdio = struct
  let derive_callback_event () : derive_decl =
    { source = "code-mode-host/tests/stdio.rs";
      header = "#[derive(Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "enum CallbackEvent {" }
  let all = [
    derive_callback_event ();
  ]
end

module CodeModeHostTestsSupportRecordingDelegate = struct
  let derive_recording_delegate () : derive_decl =
    { source = "code-mode-host/tests/support/recording_delegate.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "pub(crate) struct RecordingDelegate {" }
  let all = [
    derive_recording_delegate ();
  ]
end

module CodeModeProtocolSrcCatalog = struct
  let derive_tool_catalog_format () : derive_decl =
    { source = "code-mode-protocol/src/catalog.rs";
      header = "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum ToolCatalogFormat {" }
  let all = [
    derive_tool_catalog_format ();
  ]
end

module CodeModeProtocolSrcDescription = struct
  let derive_code_mode_tool_kind () : derive_decl =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[derive(Clone, Copy, Debug, Deserialize, Eq, PartialEq, Serialize)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Deserialize"; "Eq"; "PartialEq"; "Serialize"]; owner_kind = "enum";
      owner = "pub enum CodeModeToolKind {" }
  let derive_tool_definition () : derive_decl =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[derive(Clone, Debug, Deserialize, PartialEq, Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Deserialize"; "PartialEq"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct ToolDefinition {" }
  let derive_tool_namespace_description () : derive_decl =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ToolNamespaceDescription {" }
  let derive_exec_definition () : derive_decl =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[derive(Clone, Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct ExecDefinition {" }
  let derive_exec_definitions () : derive_decl =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[derive(Debug, Default)]"; condition = "";
      traits = ["Debug"; "Default"]; owner_kind = "struct";
      owner = "pub struct ExecDefinitions {" }
  let derive_code_mode_exec_pragma () : derive_decl =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[derive(Debug, Default, Deserialize, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "Default"; "Deserialize"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "struct CodeModeExecPragma {" }
  let derive_parsed_exec_source () : derive_decl =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[derive(Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Eq"]; owner_kind = "struct";
      owner = "pub struct ParsedExecSource {" }
  let derive_image_detail_visibility () : derive_decl =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum ImageDetailVisibility {" }
  let derive_deferred_tool_discovery () : derive_decl =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum DeferredToolDiscovery {" }
  let derive_enabled_tool_metadata () : derive_decl =
    { source = "code-mode-protocol/src/description.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq, Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct EnabledToolMetadata {" }
  let all = [
    derive_code_mode_tool_kind (); derive_tool_definition (); derive_tool_namespace_description (); derive_exec_definition ();
    derive_exec_definitions (); derive_code_mode_exec_pragma (); derive_parsed_exec_source (); derive_image_detail_visibility ();
    derive_deferred_tool_discovery (); derive_enabled_tool_metadata ();
  ]
end

module CodeModeProtocolSrcJsonSchemaTypes = struct
  let derive_schema_composition () : derive_decl =
    { source = "code-mode-protocol/src/json_schema_types.rs";
      header = "#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub enum SchemaComposition {" }
  let derive_schema_context () : derive_decl =
    { source = "code-mode-protocol/src/json_schema_types.rs";
      header = "#[derive(Clone, Copy, PartialEq, Eq)]"; condition = "";
      traits = ["Clone"; "Copy"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "enum SchemaContext<'a> {" }
  let all = [
    derive_schema_composition (); derive_schema_context ();
  ]
end

module CodeModeProtocolSrcProcessMetrics = struct
  let derive_code_mode_process_metrics () : derive_decl =
    { source = "code-mode-protocol/src/process_metrics.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct CodeModeProcessMetrics {" }
  let derive_code_mode_process_metrics_sample () : derive_decl =
    { source = "code-mode-protocol/src/process_metrics.rs";
      header = "#[derive(Clone, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum CodeModeProcessMetricsSample {" }
  let all = [
    derive_code_mode_process_metrics (); derive_code_mode_process_metrics_sample ();
  ]
end

module CodeModeProtocolSrcResponse = struct
  let derive_function_call_output_content_item () : derive_decl =
    { source = "code-mode-protocol/src/response.rs";
      header = "#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]"; condition = "";
      traits = ["Debug"; "Clone"; "Serialize"; "Deserialize"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum FunctionCallOutputContentItem {" }
  let all = [
    derive_function_call_output_content_item ();
  ]
end

module CodeModeProtocolSrcRuntime = struct
  let derive_execute_request () : derive_decl =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[derive(Clone, Debug, Deserialize, PartialEq, Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Deserialize"; "PartialEq"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct ExecuteRequest {" }
  let derive_wait_request () : derive_decl =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[derive(Clone, Debug, Deserialize, PartialEq, Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Deserialize"; "PartialEq"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct WaitRequest {" }
  let derive_terminate_request () : derive_decl =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[derive(Clone, Debug, Deserialize, PartialEq, Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Deserialize"; "PartialEq"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct TerminateRequest {" }
  let derive_wait_to_pending_request () : derive_decl =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[derive(Clone, Debug, Deserialize, PartialEq, Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Deserialize"; "PartialEq"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct WaitToPendingRequest {" }
  let derive_wait_outcome () : derive_decl =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[derive(Debug, Deserialize, PartialEq, Serialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"; "PartialEq"; "Serialize"]; owner_kind = "enum";
      owner = "pub enum WaitOutcome {" }
  let derive_execute_to_pending_outcome () : derive_decl =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[derive(Debug, Deserialize, PartialEq, Serialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"; "PartialEq"; "Serialize"]; owner_kind = "enum";
      owner = "pub enum ExecuteToPendingOutcome {" }
  let derive_wait_to_pending_outcome () : derive_decl =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[derive(Debug, Deserialize, PartialEq, Serialize)]"; condition = "";
      traits = ["Debug"; "Deserialize"; "PartialEq"; "Serialize"]; owner_kind = "enum";
      owner = "pub enum WaitToPendingOutcome {" }
  let derive_runtime_response () : derive_decl =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[derive(Clone, Debug, Deserialize, PartialEq, Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Deserialize"; "PartialEq"; "Serialize"]; owner_kind = "enum";
      owner = "pub enum RuntimeResponse {" }
  let derive_missing_code_mode_host_duration () : derive_decl =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct MissingCodeModeHostDuration;" }
  let derive_code_mode_nested_tool_call () : derive_decl =
    { source = "code-mode-protocol/src/runtime.rs";
      header = "#[derive(Clone, Debug, Deserialize, PartialEq, Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Deserialize"; "PartialEq"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct CodeModeNestedToolCall {" }
  let all = [
    derive_execute_request (); derive_wait_request (); derive_terminate_request (); derive_wait_to_pending_request ();
    derive_wait_outcome (); derive_execute_to_pending_outcome (); derive_wait_to_pending_outcome (); derive_runtime_response ();
    derive_missing_code_mode_host_duration (); derive_code_mode_nested_tool_call ();
  ]
end

module CodeModeProtocolSrcSession = struct
  let derive_code_mode_tool_result () : derive_decl =
    { source = "code-mode-protocol/src/session.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum CodeModeToolResult {" }
  let derive_code_mode_session_cell_execution_limits () : derive_decl =
    { source = "code-mode-protocol/src/session.rs";
      header = "#[derive(Clone, Debug, Default, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Default"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct CodeModeSessionCellExecutionLimits {" }
  let derive_code_mode_output_truncation () : derive_decl =
    { source = "code-mode-protocol/src/session.rs";
      header = "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum CodeModeOutputTruncation {" }
  let derive_code_mode_session_options () : derive_decl =
    { source = "code-mode-protocol/src/session.rs";
      header = "#[derive(Clone, Debug, Default, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Default"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct CodeModeSessionOptions {" }
  let derive_cell_id () : derive_decl =
    { source = "code-mode-protocol/src/session.rs";
      header = "#[derive(Clone, Debug, Deserialize, Eq, Hash, PartialEq, Serialize)]"; condition = "";
      traits = ["Clone"; "Debug"; "Deserialize"; "Eq"; "Hash"; "PartialEq"; "Serialize"]; owner_kind = "struct";
      owner = "pub struct CellId(String);" }
  let all = [
    derive_code_mode_tool_result (); derive_code_mode_session_cell_execution_limits (); derive_code_mode_output_truncation (); derive_code_mode_session_options ();
    derive_cell_id ();
  ]
end

module CodeModeProtocolSrcJsonSchemaTypesTypeExpression = struct
  let derive_type_expression () : derive_decl =
    { source = "code-mode-protocol/src/json_schema_types/type_expression.rs";
      header = "#[derive(Debug, PartialEq, Eq)]"; condition = "";
      traits = ["Debug"; "PartialEq"; "Eq"]; owner_kind = "enum";
      owner = "pub(super) enum TypeExpression {" }
  let all = [
    derive_type_expression ();
  ]
end

module CodeModeRuntimeSrcService = struct
  let derive_tool_preload () : derive_decl =
    { source = "code-mode-runtime/src/service.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub struct ToolPreload {" }
  let all = [
    derive_tool_preload ();
  ]
end

module CodeModeRuntimeSrcServiceContractTests = struct
  let derive_delegate_event () : derive_decl =
    { source = "code-mode-runtime/src/service_contract_tests.rs";
      header = "#[derive(Debug, PartialEq)]"; condition = "";
      traits = ["Debug"; "PartialEq"]; owner_kind = "enum";
      owner = "enum DelegateEvent {" }
  let all = [
    derive_delegate_event ();
  ]
end

module CodeModeRuntimeSrcServiceTests = struct
  let derive_releasable_tool_delegate () : derive_decl =
    { source = "code-mode-runtime/src/service_tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct ReleasableToolDelegate {" }
  let all = [
    derive_releasable_tool_delegate ();
  ]
end

module CodeModeRuntimeSrcV8Init = struct
  let derive_v8_jit_mode () : derive_decl =
    { source = "code-mode-runtime/src/v8_init.rs";
      header = "#[derive(Clone, Copy, Debug, Default, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub enum V8JitMode {" }
  let all = [
    derive_v8_jit_mode ();
  ]
end

module CodeModeRuntimeSrcCellActorCallbacks = struct
  let derive_callback_completion () : derive_decl =
    { source = "code-mode-runtime/src/cell_actor/callbacks.rs";
      header = "#[derive(Clone, Copy)]"; condition = "";
      traits = ["Clone"; "Copy"]; owner_kind = "enum";
      owner = "pub(super) enum CallbackCompletion {" }
  let all = [
    derive_callback_completion ();
  ]
end

module CodeModeRuntimeSrcCellActorTests = struct
  let derive_test_host () : derive_decl =
    { source = "code-mode-runtime/src/cell_actor/tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct TestHost {" }
  let derive_recording_host () : derive_decl =
    { source = "code-mode-runtime/src/cell_actor/tests.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RecordingHost {" }
  let all = [
    derive_test_host (); derive_recording_host ();
  ]
end

module CodeModeRuntimeSrcCellActorTypes = struct
  let derive_cell_error () : derive_decl =
    { source = "code-mode-runtime/src/cell_actor/types.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub(crate) enum CellError {" }
  let derive_cell_handle () : derive_decl =
    { source = "code-mode-runtime/src/cell_actor/types.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(crate) struct CellHandle {" }
  let derive_completion_commit () : derive_decl =
    { source = "code-mode-runtime/src/cell_actor/types.rs";
      header = "#[derive(Debug, PartialEq)]"; condition = "";
      traits = ["Debug"; "PartialEq"]; owner_kind = "enum";
      owner = "pub(crate) enum CompletionCommit {" }
  let all = [
    derive_cell_error (); derive_cell_handle (); derive_completion_commit ();
  ]
end

module CodeModeRuntimeSrcOutputMod = struct
  let derive_output_collector () : derive_decl =
    { source = "code-mode-runtime/src/output/mod.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "enum";
      owner = "pub(crate) enum OutputCollector {" }
  let derive_output_collector_2 () : derive_decl =
    { source = "code-mode-runtime/src/output/mod.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]"; condition = "test";
      traits = ["PartialEq"]; owner_kind = "enum";
      owner = "pub(crate) enum OutputCollector {" }
  let derive_collected_output () : derive_decl =
    { source = "code-mode-runtime/src/output/mod.rs";
      header = "#[derive(Clone, Debug, Default, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Default"; "PartialEq"]; owner_kind = "struct";
      owner = "pub(crate) struct CollectedOutput {" }
  let derive_output_gap () : derive_decl =
    { source = "code-mode-runtime/src/output/mod.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"]; owner_kind = "struct";
      owner = "struct OutputGap {" }
  let derive_output_omission () : derive_decl =
    { source = "code-mode-runtime/src/output/mod.rs";
      header = "#[derive(Clone, Copy, Debug, Default, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Default"; "PartialEq"]; owner_kind = "struct";
      owner = "struct OutputOmission {" }
  let all = [
    derive_output_collector (); derive_output_collector_2 (); derive_collected_output (); derive_output_gap ();
    derive_output_omission ();
  ]
end

module CodeModeRuntimeSrcOutputOutputCollection = struct
  let derive_retained_item () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "enum";
      owner = "enum RetainedItem {" }
  let derive_retained_item_2 () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]"; condition = "test";
      traits = ["PartialEq"]; owner_kind = "enum";
      owner = "enum RetainedItem {" }
  let derive_partial_text () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "struct PartialText {" }
  let derive_partial_text_2 () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]"; condition = "test";
      traits = ["PartialEq"]; owner_kind = "struct";
      owner = "struct PartialText {" }
  let derive_open_output () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[derive(Clone, Debug, Default)]"; condition = "";
      traits = ["Clone"; "Debug"; "Default"]; owner_kind = "struct";
      owner = "struct OpenOutput {" }
  let derive_open_output_2 () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]"; condition = "test";
      traits = ["PartialEq"]; owner_kind = "struct";
      owner = "struct OpenOutput {" }
  let derive_bounded_output () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "pub(crate) struct BoundedOutput {" }
  let derive_bounded_output_2 () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]"; condition = "test";
      traits = ["PartialEq"]; owner_kind = "struct";
      owner = "pub(crate) struct BoundedOutput {" }
  let derive_media_bytes () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[derive(Clone, Debug, Default)]"; condition = "";
      traits = ["Clone"; "Debug"; "Default"]; owner_kind = "struct";
      owner = "struct MediaBytes {" }
  let derive_media_bytes_2 () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]"; condition = "test";
      traits = ["PartialEq"]; owner_kind = "struct";
      owner = "struct MediaBytes {" }
  let derive_retention () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "enum";
      owner = "enum Retention {" }
  let derive_retention_2 () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]"; condition = "test";
      traits = ["PartialEq"]; owner_kind = "enum";
      owner = "enum Retention {" }
  let derive_head_tail_output () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "struct";
      owner = "struct HeadTailOutput {" }
  let derive_head_tail_output_2 () : derive_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]"; condition = "test";
      traits = ["PartialEq"]; owner_kind = "struct";
      owner = "struct HeadTailOutput {" }
  let all = [
    derive_retained_item (); derive_retained_item_2 (); derive_partial_text (); derive_partial_text_2 ();
    derive_open_output (); derive_open_output_2 (); derive_bounded_output (); derive_bounded_output_2 ();
    derive_media_bytes (); derive_media_bytes_2 (); derive_retention (); derive_retention_2 ();
    derive_head_tail_output (); derive_head_tail_output_2 ();
  ]
end

module CodeModeRuntimeSrcRuntimeEventChannel = struct
  let derive_runtime_event_sender () : derive_decl =
    { source = "code-mode-runtime/src/runtime/event_channel.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "enum";
      owner = "pub(crate) enum RuntimeEventSender {" }
  let all = [
    derive_runtime_event_sender ();
  ]
end

module CodeModeRuntimeSrcRuntimeMcpResult = struct
  let derive_object () : derive_decl =
    { source = "code-mode-runtime/src/runtime/mcp_result.rs";
      header = "#[derive(Deserialize, Serialize)]"; condition = "";
      traits = ["Deserialize"; "Serialize"]; owner_kind = "struct";
      owner = "struct Object<'a>(" }
  let all = [
    derive_object ();
  ]
end

module CodeModeRuntimeSrcRuntimeMod = struct
  let derive_runtime_command () : derive_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "enum";
      owner = "pub(crate) enum RuntimeCommand {" }
  let derive_pending_runtime_mode () : derive_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs";
      header = "#[derive(Clone, Copy, Debug, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "PartialEq"]; owner_kind = "enum";
      owner = "pub(crate) enum PendingRuntimeMode {" }
  let derive_runtime_control_command () : derive_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "enum";
      owner = "pub(crate) enum RuntimeControlCommand {" }
  let derive_runtime_event () : derive_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs";
      header = "#[derive(Debug)]"; condition = "";
      traits = ["Debug"]; owner_kind = "enum";
      owner = "pub(crate) enum RuntimeEvent {" }
  let derive_runtime_config () : derive_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "struct RuntimeConfig {" }
  let all = [
    derive_runtime_command (); derive_pending_runtime_mode (); derive_runtime_control_command (); derive_runtime_event ();
    derive_runtime_config ();
  ]
end

module CodeModeRuntimeSrcSessionRuntimeTypes = struct
  let derive_cell_id () : derive_decl =
    { source = "code-mode-runtime/src/session_runtime/types.rs";
      header = "#[derive(Clone, Debug, Eq, Hash, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "Hash"; "PartialEq"]; owner_kind = "struct";
      owner = "pub(crate) struct CellId(String);" }
  let derive_observe_mode () : derive_decl =
    { source = "code-mode-runtime/src/session_runtime/types.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub(crate) enum ObserveMode {" }
  let derive_cell_event () : derive_decl =
    { source = "code-mode-runtime/src/session_runtime/types.rs";
      header = "#[derive(Clone, Debug)]"; condition = "";
      traits = ["Clone"; "Debug"]; owner_kind = "enum";
      owner = "pub(crate) enum CellEvent {" }
  let derive_cell_event_2 () : derive_decl =
    { source = "code-mode-runtime/src/session_runtime/types.rs";
      header = "#[cfg_attr(test, derive(PartialEq))]"; condition = "test";
      traits = ["PartialEq"]; owner_kind = "enum";
      owner = "pub(crate) enum CellEvent {" }
  let derive_tool_name () : derive_decl =
    { source = "code-mode-runtime/src/session_runtime/types.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "struct";
      owner = "pub(crate) struct ToolName {" }
  let derive_tool_kind () : derive_decl =
    { source = "code-mode-runtime/src/session_runtime/types.rs";
      header = "#[derive(Clone, Copy, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Copy"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub(crate) enum ToolKind {" }
  let derive_error () : derive_decl =
    { source = "code-mode-runtime/src/session_runtime/types.rs";
      header = "#[derive(Clone, Debug, Eq, PartialEq)]"; condition = "";
      traits = ["Clone"; "Debug"; "Eq"; "PartialEq"]; owner_kind = "enum";
      owner = "pub(crate) enum Error {" }
  let all = [
    derive_cell_id (); derive_observe_mode (); derive_cell_event (); derive_cell_event_2 ();
    derive_tool_name (); derive_tool_kind (); derive_error ();
  ]
end

module CodeModeRuntimeSrcUiFailures = struct
  let derive_failures () : derive_decl =
    { source = "code-mode-runtime/src/ui/failures.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct Failures {" }
  let all = [
    derive_failures ();
  ]
end

module CodeModeRuntimeSrcUiWatchdog = struct
  let derive_execution () : derive_decl =
    { source = "code-mode-runtime/src/ui/watchdog.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct Execution {" }
  let derive_observer () : derive_decl =
    { source = "code-mode-runtime/src/ui/watchdog.rs";
      header = "#[derive(Clone)]"; condition = "";
      traits = ["Clone"]; owner_kind = "struct";
      owner = "pub(super) struct Observer(Shared);" }
  let all = [
    derive_execution (); derive_observer ();
  ]
end

module CodeModeRuntimeTestsToolPreloads = struct
  let derive_recording_delegate () : derive_decl =
    { source = "code-mode-runtime/tests/tool_preloads.rs";
      header = "#[derive(Default)]"; condition = "";
      traits = ["Default"]; owner_kind = "struct";
      owner = "struct RecordingDelegate(Mutex<Vec<ToolName>>);" }
  let all = [
    derive_recording_delegate ();
  ]
end

let all_decls =
  CodeModeSrcDisabled.all @ CodeModeSrcToolCatalog.all @ CodeModeSrcGrpcSessionDeadline.all @ CodeModeSrcGrpcSessionGenerationTests.all @ CodeModeSrcGrpcSessionMod.all @ CodeModeSrcGrpcSessionReconnect.all @ CodeModeSrcGrpcSessionState.all @ CodeModeHostSrcMain.all @ CodeModeHostSrcTransport.all @ CodeModeHostSrcGrpcEvents.all @ CodeModeHostSrcGrpcMod.all @ CodeModeHostSrcGrpcSession.all @ CodeModeHostTestsSettled.all @ CodeModeHostTestsStdio.all @ CodeModeHostTestsSupportRecordingDelegate.all @ CodeModeProtocolSrcCatalog.all @ CodeModeProtocolSrcDescription.all @ CodeModeProtocolSrcJsonSchemaTypes.all @ CodeModeProtocolSrcProcessMetrics.all @ CodeModeProtocolSrcResponse.all @ CodeModeProtocolSrcRuntime.all @ CodeModeProtocolSrcSession.all @ CodeModeProtocolSrcJsonSchemaTypesTypeExpression.all @ CodeModeRuntimeSrcService.all @ CodeModeRuntimeSrcServiceContractTests.all @ CodeModeRuntimeSrcServiceTests.all @ CodeModeRuntimeSrcV8Init.all @ CodeModeRuntimeSrcCellActorCallbacks.all @ CodeModeRuntimeSrcCellActorTests.all @ CodeModeRuntimeSrcCellActorTypes.all @ CodeModeRuntimeSrcOutputMod.all @ CodeModeRuntimeSrcOutputOutputCollection.all @ CodeModeRuntimeSrcRuntimeEventChannel.all @ CodeModeRuntimeSrcRuntimeMcpResult.all @ CodeModeRuntimeSrcRuntimeMod.all @ CodeModeRuntimeSrcSessionRuntimeTypes.all @ CodeModeRuntimeSrcUiFailures.all @ CodeModeRuntimeSrcUiWatchdog.all @ CodeModeRuntimeTestsToolPreloads.all
let total_traits = total_traits_of all_decls
