(* Completeness deepening round 21 (2026-12-25, tools
   line): remaining named surface is 0 and the fn,
   non-fn item, impl-block and module-declaration
   layers are closed, so this round opens the
   re-export layer -- every [pub use] / [pub(crate)
   use] / [pub(super) use] declaration, the public
   type/name surface each owning crate presents.
   Masked census over the 18 owning crates (upstream
   52baeae; registry/selftest/named-surface text
   excluded; string/comment/char-literal masked)
   finds 688 re-export declarations (590 pub, 94
   pub(crate), 4 pub(super); 53 source files; 9 glob,
   21 aliased, no grouped use trees -- rustfmt has
   split every group into single-leaf declarations,
   so 688 leaves; 3 with an immediately preceding
   attribute/doc line), every header absent verbatim
   from occx/lib/tools body text, and an anywhere
   (not only line-start) recount also finds 688, so
   the denominator has no inline remainder.  This
   module bodies the code-mode x4 share
   (105 occurrences) semantic 1:1: each
   declaration is a real binding returning its
   source, visibility, attributes verbatim,
   declaration header verbatim (whitespace
   collapsed), the use-tree root segment and the
   expanded leaf paths (alias kept as [path as
   name], glob kept as [path::*]).  Host effects
   stay with the caller via [run]'s check callback.
   ococ overlap: ococ has no re-export surface;
   registered only, no replacement.  Private [use]
   imports are the next, much larger layer and are
   not claimed here. *)

type reexport_decl = {
  source : string; visibility : string;
  attributes : string list; header : string;
  root : string; leaves : string list; }
let bodied_occurrences = 105
let run ~check decl = check decl
let count_visibility vis decls =
  List.length (List.filter (fun d -> d.visibility = vis) decls)
let public_decls decls =
  List.filter (fun d -> d.visibility = "pub") decls
let crate_decls decls =
  List.filter (fun d -> d.visibility = "pub(crate)") decls
let find_root root decls =
  List.filter (fun d -> d.root = root) decls
let exported_name decl =
  match decl.leaves with
  | [] -> ""
  | leaf :: _ ->
      let base =
        let rec find_as i =
          if i + 4 > String.length leaf then None
          else if String.sub leaf i 4 = " as " then Some i
          else find_as (i + 1)
        in
        match find_as 0 with
        | Some i ->
            String.sub leaf (i + 4) (String.length leaf - i - 4)
        | None -> leaf
      in
      (match String.rindex_opt base ':' with
       | Some i -> String.sub base (i + 1) (String.length base - i - 1)
       | None -> base)
let find_export name decls =
  List.filter (fun d -> exported_name d = name) decls
let is_glob decl =
  List.exists
    (fun l ->
      let n = String.length l in
      n >= 3 && String.sub l (n - 3) 3 = "::*")
    decl.leaves
let is_alias decl =
  List.exists
    (fun l ->
      let rec go i =
        i + 4 <= String.length l
        && (String.sub l i 4 = " as " || go (i + 1))
      in
      go 0)
    decl.leaves
let total_leaves_of decls =
  List.fold_left (fun acc d -> acc + List.length d.leaves) 0 decls


module CodeModeHostSrcGrpcValidation = struct
  let use_max_identifier_bytes () : reexport_decl =
    { source = "code-mode-host/src/grpc/validation.rs"; visibility = "pub(super)";
      attributes = [];
      header = "pub(super) use codex_code_mode_protocol::grpc::MAX_IDENTIFIER_BYTES;";
      root = "codex_code_mode_protocol"; leaves = ["codex_code_mode_protocol::grpc::MAX_IDENTIFIER_BYTES"] }
  let all = [
    use_max_identifier_bytes ();
  ]
end

module CodeModeHostSrcLib = struct
  let use_grpccodemodehost () : reexport_decl =
    { source = "code-mode-host/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use self::grpc::GrpcCodeModeHost;";
      root = "self"; leaves = ["self::grpc::GrpcCodeModeHost"] }
  let use_codemodeprocessmetricscollector () : reexport_decl =
    { source = "code-mode-host/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use self::process_metrics::CodeModeProcessMetricsCollector;";
      root = "self"; leaves = ["self::process_metrics::CodeModeProcessMetricsCollector"] }
  let use_default_listen_url () : reexport_decl =
    { source = "code-mode-host/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use self::transport::DEFAULT_LISTEN_URL;";
      root = "self"; leaves = ["self::transport::DEFAULT_LISTEN_URL"] }
  let use_codemodeprocessmetrics () : reexport_decl =
    { source = "code-mode-host/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_code_mode_protocol::CodeModeProcessMetrics;";
      root = "codex_code_mode_protocol"; leaves = ["codex_code_mode_protocol::CodeModeProcessMetrics"] }
  let all = [
    use_grpccodemodehost ();
    use_codemodeprocessmetricscollector ();
    use_default_listen_url ();
    use_codemodeprocessmetrics ();
  ]
end

module CodeModeProtocolSrcGrpcMod = struct
  let use_glob_v1 () : reexport_decl =
    { source = "code-mode-protocol/src/grpc/mod.rs"; visibility = "pub";
      attributes = ["#[cfg(codex_bazel)]"];
      header = "pub use code_mode_proto::codex::code_mode::v1::*;";
      root = "code_mode_proto"; leaves = ["code_mode_proto::codex::code_mode::v1::*"] }
  let all = [
    use_glob_v1 ();
  ]
end

module CodeModeProtocolSrcLib = struct
  let use_toolcatalogformat () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use catalog::ToolCatalogFormat;";
      root = "catalog"; leaves = ["catalog::ToolCatalogFormat"] }
  let use_code_mode_pragma_prefix () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::CODE_MODE_PRAGMA_PREFIX;";
      root = "description"; leaves = ["description::CODE_MODE_PRAGMA_PREFIX"] }
  let use_codemodetoolkind () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::CodeModeToolKind;";
      root = "description"; leaves = ["description::CodeModeToolKind"] }
  let use_deferredtooldiscovery () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::DeferredToolDiscovery;";
      root = "description"; leaves = ["description::DeferredToolDiscovery"] }
  let use_enabledtoolmetadata () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::EnabledToolMetadata;";
      root = "description"; leaves = ["description::EnabledToolMetadata"] }
  let use_execdefinition () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::ExecDefinition;";
      root = "description"; leaves = ["description::ExecDefinition"] }
  let use_execdefinitions () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::ExecDefinitions;";
      root = "description"; leaves = ["description::ExecDefinitions"] }
  let use_imagedetailvisibility () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::ImageDetailVisibility;";
      root = "description"; leaves = ["description::ImageDetailVisibility"] }
  let use_tool_search_guidance () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::TOOL_SEARCH_GUIDANCE;";
      root = "description"; leaves = ["description::TOOL_SEARCH_GUIDANCE"] }
  let use_tooldefinition () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::ToolDefinition;";
      root = "description"; leaves = ["description::ToolDefinition"] }
  let use_toolnamespacedescription () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::ToolNamespaceDescription;";
      root = "description"; leaves = ["description::ToolNamespaceDescription"] }
  let use_augment_tool_definition () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::augment_tool_definition;";
      root = "description"; leaves = ["description::augment_tool_definition"] }
  let use_build_exec_tool_description_and_definitions () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::build_exec_tool_description_and_definitions;";
      root = "description"; leaves = ["description::build_exec_tool_description_and_definitions"] }
  let use_build_wait_tool_description () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::build_wait_tool_description;";
      root = "description"; leaves = ["description::build_wait_tool_description"] }
  let use_description_with_instructions () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::description_with_instructions;";
      root = "description"; leaves = ["description::description_with_instructions"] }
  let use_enabled_tool_metadata () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::enabled_tool_metadata;";
      root = "description"; leaves = ["description::enabled_tool_metadata"] }
  let use_is_code_mode_nested_tool () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::is_code_mode_nested_tool;";
      root = "description"; leaves = ["description::is_code_mode_nested_tool"] }
  let use_normalize_code_mode_identifier () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::normalize_code_mode_identifier;";
      root = "description"; leaves = ["description::normalize_code_mode_identifier"] }
  let use_parse_exec_source () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::parse_exec_source;";
      root = "description"; leaves = ["description::parse_exec_source"] }
  let use_render_code_mode_sample () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::render_code_mode_sample;";
      root = "description"; leaves = ["description::render_code_mode_sample"] }
  let use_render_code_mode_signature () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::render_code_mode_signature;";
      root = "description"; leaves = ["description::render_code_mode_signature"] }
  let use_split_tool_declaration () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use description::split_tool_declaration;";
      root = "description"; leaves = ["description::split_tool_declaration"] }
  let use_default_input_schema_max_bytes () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use json_schema_types::DEFAULT_INPUT_SCHEMA_MAX_BYTES;";
      root = "json_schema_types"; leaves = ["json_schema_types::DEFAULT_INPUT_SCHEMA_MAX_BYTES"] }
  let use_schemacomposition () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use json_schema_types::SchemaComposition;";
      root = "json_schema_types"; leaves = ["json_schema_types::SchemaComposition"] }
  let use_render_json_schema_to_typescript () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use json_schema_types::render_json_schema_to_typescript;";
      root = "json_schema_types"; leaves = ["json_schema_types::render_json_schema_to_typescript"] }
  let use_codemodeprocessmetrics () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use process_metrics::CodeModeProcessMetrics;";
      root = "process_metrics"; leaves = ["process_metrics::CodeModeProcessMetrics"] }
  let use_codemodeprocessmetricssample () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use process_metrics::CodeModeProcessMetricsSample;";
      root = "process_metrics"; leaves = ["process_metrics::CodeModeProcessMetricsSample"] }
  let use_default_image_detail () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use response::DEFAULT_IMAGE_DETAIL;";
      root = "response"; leaves = ["response::DEFAULT_IMAGE_DETAIL"] }
  let use_functioncalloutputcontentitem () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use response::FunctionCallOutputContentItem;";
      root = "response"; leaves = ["response::FunctionCallOutputContentItem"] }
  let use_imagedetail () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use response::ImageDetail;";
      root = "response"; leaves = ["response::ImageDetail"] }
  let use_codemodenestedtoolcall () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::CodeModeNestedToolCall;";
      root = "runtime"; leaves = ["runtime::CodeModeNestedToolCall"] }
  let use_default_exec_yield_time_ms () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::DEFAULT_EXEC_YIELD_TIME_MS;";
      root = "runtime"; leaves = ["runtime::DEFAULT_EXEC_YIELD_TIME_MS"] }
  let use_default_max_output_tokens_per_exec_call () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::DEFAULT_MAX_OUTPUT_TOKENS_PER_EXEC_CALL;";
      root = "runtime"; leaves = ["runtime::DEFAULT_MAX_OUTPUT_TOKENS_PER_EXEC_CALL"] }
  let use_default_wait_yield_time_ms () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::DEFAULT_WAIT_YIELD_TIME_MS;";
      root = "runtime"; leaves = ["runtime::DEFAULT_WAIT_YIELD_TIME_MS"] }
  let use_executerequest () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::ExecuteRequest;";
      root = "runtime"; leaves = ["runtime::ExecuteRequest"] }
  let use_executetopendingoutcome () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::ExecuteToPendingOutcome;";
      root = "runtime"; leaves = ["runtime::ExecuteToPendingOutcome"] }
  let use_missingcodemodehostduration () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::MissingCodeModeHostDuration;";
      root = "runtime"; leaves = ["runtime::MissingCodeModeHostDuration"] }
  let use_runtimeresponse () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::RuntimeResponse;";
      root = "runtime"; leaves = ["runtime::RuntimeResponse"] }
  let use_terminaterequest () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::TerminateRequest;";
      root = "runtime"; leaves = ["runtime::TerminateRequest"] }
  let use_waitoutcome () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::WaitOutcome;";
      root = "runtime"; leaves = ["runtime::WaitOutcome"] }
  let use_waitrequest () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::WaitRequest;";
      root = "runtime"; leaves = ["runtime::WaitRequest"] }
  let use_waittopendingoutcome () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::WaitToPendingOutcome;";
      root = "runtime"; leaves = ["runtime::WaitToPendingOutcome"] }
  let use_waittopendingrequest () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use runtime::WaitToPendingRequest;";
      root = "runtime"; leaves = ["runtime::WaitToPendingRequest"] }
  let use_cellid () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::CellId;";
      root = "session"; leaves = ["session::CellId"] }
  let use_codemodeoutputtruncation () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::CodeModeOutputTruncation;";
      root = "session"; leaves = ["session::CodeModeOutputTruncation"] }
  let use_codemodesession () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::CodeModeSession;";
      root = "session"; leaves = ["session::CodeModeSession"] }
  let use_codemodesessioncellexecutionlimits () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::CodeModeSessionCellExecutionLimits;";
      root = "session"; leaves = ["session::CodeModeSessionCellExecutionLimits"] }
  let use_codemodesessiondelegate () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::CodeModeSessionDelegate;";
      root = "session"; leaves = ["session::CodeModeSessionDelegate"] }
  let use_codemodesessionoptions () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::CodeModeSessionOptions;";
      root = "session"; leaves = ["session::CodeModeSessionOptions"] }
  let use_codemodesessionprovider () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::CodeModeSessionProvider;";
      root = "session"; leaves = ["session::CodeModeSessionProvider"] }
  let use_codemodesessionproviderfuture () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::CodeModeSessionProviderFuture;";
      root = "session"; leaves = ["session::CodeModeSessionProviderFuture"] }
  let use_codemodesessionresultfuture () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::CodeModeSessionResultFuture;";
      root = "session"; leaves = ["session::CodeModeSessionResultFuture"] }
  let use_codemodetoolresult () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::CodeModeToolResult;";
      root = "session"; leaves = ["session::CodeModeToolResult"] }
  let use_noopcodemodesessiondelegate () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::NoopCodeModeSessionDelegate;";
      root = "session"; leaves = ["session::NoopCodeModeSessionDelegate"] }
  let use_notificationfuture () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::NotificationFuture;";
      root = "session"; leaves = ["session::NotificationFuture"] }
  let use_startedcell () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::StartedCell;";
      root = "session"; leaves = ["session::StartedCell"] }
  let use_toolinvocationfuture () : reexport_decl =
    { source = "code-mode-protocol/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use session::ToolInvocationFuture;";
      root = "session"; leaves = ["session::ToolInvocationFuture"] }
  let all = [
    use_toolcatalogformat ();
    use_code_mode_pragma_prefix ();
    use_codemodetoolkind ();
    use_deferredtooldiscovery ();
    use_enabledtoolmetadata ();
    use_execdefinition ();
    use_execdefinitions ();
    use_imagedetailvisibility ();
    use_tool_search_guidance ();
    use_tooldefinition ();
    use_toolnamespacedescription ();
    use_augment_tool_definition ();
    use_build_exec_tool_description_and_definitions ();
    use_build_wait_tool_description ();
    use_description_with_instructions ();
    use_enabled_tool_metadata ();
    use_is_code_mode_nested_tool ();
    use_normalize_code_mode_identifier ();
    use_parse_exec_source ();
    use_render_code_mode_sample ();
    use_render_code_mode_signature ();
    use_split_tool_declaration ();
    use_default_input_schema_max_bytes ();
    use_schemacomposition ();
    use_render_json_schema_to_typescript ();
    use_codemodeprocessmetrics ();
    use_codemodeprocessmetricssample ();
    use_default_image_detail ();
    use_functioncalloutputcontentitem ();
    use_imagedetail ();
    use_codemodenestedtoolcall ();
    use_default_exec_yield_time_ms ();
    use_default_max_output_tokens_per_exec_call ();
    use_default_wait_yield_time_ms ();
    use_executerequest ();
    use_executetopendingoutcome ();
    use_missingcodemodehostduration ();
    use_runtimeresponse ();
    use_terminaterequest ();
    use_waitoutcome ();
    use_waitrequest ();
    use_waittopendingoutcome ();
    use_waittopendingrequest ();
    use_cellid ();
    use_codemodeoutputtruncation ();
    use_codemodesession ();
    use_codemodesessioncellexecutionlimits ();
    use_codemodesessiondelegate ();
    use_codemodesessionoptions ();
    use_codemodesessionprovider ();
    use_codemodesessionproviderfuture ();
    use_codemodesessionresultfuture ();
    use_codemodetoolresult ();
    use_noopcodemodesessiondelegate ();
    use_notificationfuture ();
    use_startedcell ();
    use_toolinvocationfuture ();
  ]
end

module CodeModeProtocolSrcResponse = struct
  let use_default_image_detail () : reexport_decl =
    { source = "code-mode-protocol/src/response.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_protocol::models::DEFAULT_IMAGE_DETAIL;";
      root = "codex_protocol"; leaves = ["codex_protocol::models::DEFAULT_IMAGE_DETAIL"] }
  let use_imagedetail () : reexport_decl =
    { source = "code-mode-protocol/src/response.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_protocol::models::ImageDetail;";
      root = "codex_protocol"; leaves = ["codex_protocol::models::ImageDetail"] }
  let all = [
    use_default_image_detail ();
    use_imagedetail ();
  ]
end

module CodeModeRuntimeSrcCellActorMod = struct
  let use_cellerror () : reexport_decl =
    { source = "code-mode-runtime/src/cell_actor/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::CellError;";
      root = "self"; leaves = ["self::types::CellError"] }
  let use_celleventfuture () : reexport_decl =
    { source = "code-mode-runtime/src/cell_actor/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::CellEventFuture;";
      root = "self"; leaves = ["self::types::CellEventFuture"] }
  let use_cellhandle () : reexport_decl =
    { source = "code-mode-runtime/src/cell_actor/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::CellHandle;";
      root = "self"; leaves = ["self::types::CellHandle"] }
  let use_cellhost () : reexport_decl =
    { source = "code-mode-runtime/src/cell_actor/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::CellHost;";
      root = "self"; leaves = ["self::types::CellHost"] }
  let use_cellstate () : reexport_decl =
    { source = "code-mode-runtime/src/cell_actor/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::CellState;";
      root = "self"; leaves = ["self::types::CellState"] }
  let use_celltoolcall () : reexport_decl =
    { source = "code-mode-runtime/src/cell_actor/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::CellToolCall;";
      root = "self"; leaves = ["self::types::CellToolCall"] }
  let use_completioncommit () : reexport_decl =
    { source = "code-mode-runtime/src/cell_actor/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::CompletionCommit;";
      root = "self"; leaves = ["self::types::CompletionCommit"] }
  let all = [
    use_cellerror ();
    use_celleventfuture ();
    use_cellhandle ();
    use_cellhost ();
    use_cellstate ();
    use_celltoolcall ();
    use_completioncommit ();
  ]
end

module CodeModeRuntimeSrcLib = struct
  let use_glob_codex_code_mode_protocol () : reexport_decl =
    { source = "code-mode-runtime/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_code_mode_protocol::*;";
      root = "codex_code_mode_protocol"; leaves = ["codex_code_mode_protocol::*"] }
  let use_inprocesscodemodesession () : reexport_decl =
    { source = "code-mode-runtime/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use service::InProcessCodeModeSession;";
      root = "service"; leaves = ["service::InProcessCodeModeSession"] }
  let use_toolpreload () : reexport_decl =
    { source = "code-mode-runtime/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use service::ToolPreload;";
      root = "service"; leaves = ["service::ToolPreload"] }
  let use_run_ui_sandbox () : reexport_decl =
    { source = "code-mode-runtime/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use ui::run as run_ui_sandbox;";
      root = "ui"; leaves = ["ui::run as run_ui_sandbox"] }
  let use_v8jitmode () : reexport_decl =
    { source = "code-mode-runtime/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use v8_init::V8JitMode;";
      root = "v8_init"; leaves = ["v8_init::V8JitMode"] }
  let use_initialize_v8 () : reexport_decl =
    { source = "code-mode-runtime/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use v8_init::initialize_v8;";
      root = "v8_init"; leaves = ["v8_init::initialize_v8"] }
  let all = [
    use_glob_codex_code_mode_protocol ();
    use_inprocesscodemodesession ();
    use_toolpreload ();
    use_run_ui_sandbox ();
    use_v8jitmode ();
    use_initialize_v8 ();
  ]
end

module CodeModeRuntimeSrcOutputMod = struct
  let use_boundedoutput () : reexport_decl =
    { source = "code-mode-runtime/src/output/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use output_collection::BoundedOutput;";
      root = "output_collection"; leaves = ["output_collection::BoundedOutput"] }
  let use_max_output_items () : reexport_decl =
    { source = "code-mode-runtime/src/output/mod.rs"; visibility = "pub(crate)";
      attributes = ["#[cfg(test)]"];
      header = "pub(crate) use output_collection::MAX_OUTPUT_ITEMS;";
      root = "output_collection"; leaves = ["output_collection::MAX_OUTPUT_ITEMS"] }
  let use_render_output () : reexport_decl =
    { source = "code-mode-runtime/src/output/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use output_render::render_output;";
      root = "output_render"; leaves = ["output_render::render_output"] }
  let all = [
    use_boundedoutput ();
    use_max_output_items ();
    use_render_output ();
  ]
end

module CodeModeRuntimeSrcOutputOutputCollection = struct
  let use_max_audio_bytes () : reexport_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs"; visibility = "pub(super)";
      attributes = [];
      header = "pub(super) use codex_code_mode_protocol::host::BOUNDED_OUTPUT_MAX_AUDIO_BYTES as MAX_AUDIO_BYTES;";
      root = "codex_code_mode_protocol"; leaves = ["codex_code_mode_protocol::host::BOUNDED_OUTPUT_MAX_AUDIO_BYTES as MAX_AUDIO_BYTES"] }
  let use_max_output_bytes () : reexport_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs"; visibility = "pub(super)";
      attributes = [];
      header = "pub(super) use codex_code_mode_protocol::host::BOUNDED_OUTPUT_MAX_BYTES as MAX_OUTPUT_BYTES;";
      root = "codex_code_mode_protocol"; leaves = ["codex_code_mode_protocol::host::BOUNDED_OUTPUT_MAX_BYTES as MAX_OUTPUT_BYTES"] }
  let use_max_image_bytes () : reexport_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs"; visibility = "pub(super)";
      attributes = [];
      header = "pub(super) use codex_code_mode_protocol::host::BOUNDED_OUTPUT_MAX_IMAGE_BYTES as MAX_IMAGE_BYTES;";
      root = "codex_code_mode_protocol"; leaves = ["codex_code_mode_protocol::host::BOUNDED_OUTPUT_MAX_IMAGE_BYTES as MAX_IMAGE_BYTES"] }
  let all = [
    use_max_audio_bytes ();
    use_max_output_bytes ();
    use_max_image_bytes ();
  ]
end

module CodeModeRuntimeSrcRuntimeMod = struct
  let use_runtimeeventreceiver () : reexport_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use event_channel::RuntimeEventReceiver;";
      root = "event_channel"; leaves = ["event_channel::RuntimeEventReceiver"] }
  let use_runtimeeventsender () : reexport_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use event_channel::RuntimeEventSender;";
      root = "event_channel"; leaves = ["event_channel::RuntimeEventSender"] }
  let use_runtime_event_channel () : reexport_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use event_channel::runtime_event_channel;";
      root = "event_channel"; leaves = ["event_channel::runtime_event_channel"] }
  let all = [
    use_runtimeeventreceiver ();
    use_runtimeeventsender ();
    use_runtime_event_channel ();
  ]
end

module CodeModeRuntimeSrcSessionRuntimeMod = struct
  let use_outputitem () : reexport_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use codex_code_mode_protocol::FunctionCallOutputContentItem as OutputItem;";
      root = "codex_code_mode_protocol"; leaves = ["codex_code_mode_protocol::FunctionCallOutputContentItem as OutputItem"] }
  let use_cellevent () : reexport_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::CellEvent;";
      root = "self"; leaves = ["self::types::CellEvent"] }
  let use_cellid () : reexport_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::CellId;";
      root = "self"; leaves = ["self::types::CellId"] }
  let use_createcellrequest () : reexport_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::CreateCellRequest;";
      root = "self"; leaves = ["self::types::CreateCellRequest"] }
  let use_error () : reexport_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::Error;";
      root = "self"; leaves = ["self::types::Error"] }
  let use_nestedtoolcall () : reexport_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::NestedToolCall;";
      root = "self"; leaves = ["self::types::NestedToolCall"] }
  let use_observation () : reexport_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::Observation;";
      root = "self"; leaves = ["self::types::Observation"] }
  let use_observemode () : reexport_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::ObserveMode;";
      root = "self"; leaves = ["self::types::ObserveMode"] }
  let use_sessionruntimedelegate () : reexport_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::SessionRuntimeDelegate;";
      root = "self"; leaves = ["self::types::SessionRuntimeDelegate"] }
  let use_toolcatalog () : reexport_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::ToolCatalog;";
      root = "self"; leaves = ["self::types::ToolCatalog"] }
  let use_toolkind () : reexport_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::ToolKind;";
      root = "self"; leaves = ["self::types::ToolKind"] }
  let use_toolname () : reexport_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; visibility = "pub(crate)";
      attributes = [];
      header = "pub(crate) use self::types::ToolName;";
      root = "self"; leaves = ["self::types::ToolName"] }
  let all = [
    use_outputitem ();
    use_cellevent ();
    use_cellid ();
    use_createcellrequest ();
    use_error ();
    use_nestedtoolcall ();
    use_observation ();
    use_observemode ();
    use_sessionruntimedelegate ();
    use_toolcatalog ();
    use_toolkind ();
    use_toolname ();
  ]
end

module CodeModeSrcGrpcSessionMod = struct
  let use_grpcsessionopenerror () : reexport_decl =
    { source = "code-mode/src/grpc_session/mod.rs"; visibility = "pub";
      attributes = [];
      header = "pub use self::deadline::GrpcSessionOpenError;";
      root = "self"; leaves = ["self::deadline::GrpcSessionOpenError"] }
  let all = [
    use_grpcsessionopenerror ();
  ]
end

module CodeModeSrcLib = struct
  let use_glob_codex_code_mode_protocol () : reexport_decl =
    { source = "code-mode/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use codex_code_mode_protocol::*;";
      root = "codex_code_mode_protocol"; leaves = ["codex_code_mode_protocol::*"] }
  let use_disabledcodemodesessionprovider () : reexport_decl =
    { source = "code-mode/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use disabled::DisabledCodeModeSessionProvider;";
      root = "disabled"; leaves = ["disabled::DisabledCodeModeSessionProvider"] }
  let use_grpccallkind () : reexport_decl =
    { source = "code-mode/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use grpc_session::GrpcCallKind;";
      root = "grpc_session"; leaves = ["grpc_session::GrpcCallKind"] }
  let use_grpccodemodesessionprovider () : reexport_decl =
    { source = "code-mode/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use grpc_session::GrpcCodeModeSessionProvider;";
      root = "grpc_session"; leaves = ["grpc_session::GrpcCodeModeSessionProvider"] }
  let use_grpcsessionopenerror () : reexport_decl =
    { source = "code-mode/src/lib.rs"; visibility = "pub";
      attributes = [];
      header = "pub use grpc_session::GrpcSessionOpenError;";
      root = "grpc_session"; leaves = ["grpc_session::GrpcSessionOpenError"] }
  let all = [
    use_glob_codex_code_mode_protocol ();
    use_disabledcodemodesessionprovider ();
    use_grpccallkind ();
    use_grpccodemodesessionprovider ();
    use_grpcsessionopenerror ();
  ]
end

let all_decls =
  List.concat [
    CodeModeHostSrcGrpcValidation.all;
    CodeModeHostSrcLib.all;
    CodeModeProtocolSrcGrpcMod.all;
    CodeModeProtocolSrcLib.all;
    CodeModeProtocolSrcResponse.all;
    CodeModeRuntimeSrcCellActorMod.all;
    CodeModeRuntimeSrcLib.all;
    CodeModeRuntimeSrcOutputMod.all;
    CodeModeRuntimeSrcOutputOutputCollection.all;
    CodeModeRuntimeSrcRuntimeMod.all;
    CodeModeRuntimeSrcSessionRuntimeMod.all;
    CodeModeSrcGrpcSessionMod.all;
    CodeModeSrcLib.all;
  ]
let total_leaves = total_leaves_of all_decls
