(* Completeness deepening round 20 (2026-12-25, tools
   line): remaining named surface is 0 and the fn,
   non-fn item and impl-block layers are closed, so
   this round opens the module-declaration layer.
   Masked census over the 18 owning crates (upstream
   52baeae; registry/selftest/named-surface text
   excluded; string/comment/char-literal masked)
   finds 637 line-start module declarations (584
   file, 53 inline, all inline private; 558 private,
   68 pub(crate), 9 pub, 2 pub(super); 275 with
   attributes -- 446 total, 222 #[cfg], 220 #[path],
   2 #[allow], 1 #[expect], 1 doc line -- and 3 nested
   inside an inline module), every header absent
   verbatim from occx/lib/tools body text.  This
   module bodies the code-mode, code-mode-host, code-mode-protocol
   and code-mode-runtime share
   (112 occurrences) semantic 1:1: each declaration
   is a real binding returning its source, name,
   visibility, kind, attributes verbatim, declaration
   header verbatim (whitespace collapsed), enclosing
   inline modules, the resolved target file for file
   modules (Rust 2018 path rules plus #[path] and
   crate-root tests/benches/bin handling; all 584
   resolve), and ordered direct members for inline
   modules (1065 across all modules).  Host
   effects stay with the caller via [run]'s check
   callback.  ococ overlap: ococ has no
   module-declaration surface; registered only, no
   replacement. *)

type decl_kind = File | Inline
type module_decl = {
  source : string; name : string; visibility : string;
  kind : decl_kind; attributes : string list;
  header : string; target : string;
  enclosing : string list; members : string list; }
let bodied_occurrences = 112
let run ~check decl = check decl
let count_kind kind decls =
  List.length (List.filter (fun d -> d.kind = kind) decls)
let file_decls decls = List.filter (fun d -> d.kind = File) decls
let inline_decls decls =
  List.filter (fun d -> d.kind = Inline) decls
let find_name name decls =
  List.filter (fun d -> d.name = name) decls
let has_attribute_prefix prefix decl =
  List.exists
    (fun a ->
      String.length a >= String.length prefix
      && String.sub a 0 (String.length prefix) = prefix)
    decl.attributes
let is_cfg_test decl =
  List.exists
    (fun a -> a = "#[cfg(test)]" || a = "#[cfg(all(test, unix))]")
    decl.attributes
let is_test_module decl = decl.name = "tests" || is_cfg_test decl
let total_members_of decls =
  List.fold_left (fun acc d -> acc + List.length d.members) 0 decls


module CodeModeSrcGrpcSessionCallbacks = struct
  let mod_tests () : module_decl =
    { source = "code-mode/src/grpc_session/callbacks.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"callbacks_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode/src/grpc_session/callbacks_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeSrcGrpcSessionCompletion = struct
  let mod_tests () : module_decl =
    { source = "code-mode/src/grpc_session/completion.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"completion_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode/src/grpc_session/completion_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeSrcGrpcSessionConversion = struct
  let mod_tests () : module_decl =
    { source = "code-mode/src/grpc_session/conversion.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"conversion_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode/src/grpc_session/conversion_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeSrcGrpcSessionDeadline = struct
  let mod_tests () : module_decl =
    { source = "code-mode/src/grpc_session/deadline.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"deadline_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode/src/grpc_session/deadline_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeSrcGrpcSessionGeneration = struct
  let mod_tests () : module_decl =
    { source = "code-mode/src/grpc_session/generation.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"generation_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode/src/grpc_session/generation_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeSrcGrpcSessionMod = struct
  let mod_callbacks () : module_decl =
    { source = "code-mode/src/grpc_session/mod.rs"; name = "callbacks";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod callbacks;"; target = "code-mode/src/grpc_session/callbacks.rs";
      enclosing = [];
      members = [] }
  let mod_completion () : module_decl =
    { source = "code-mode/src/grpc_session/mod.rs"; name = "completion";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod completion;"; target = "code-mode/src/grpc_session/completion.rs";
      enclosing = [];
      members = [] }
  let mod_conversion () : module_decl =
    { source = "code-mode/src/grpc_session/mod.rs"; name = "conversion";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod conversion;"; target = "code-mode/src/grpc_session/conversion.rs";
      enclosing = [];
      members = [] }
  let mod_deadline () : module_decl =
    { source = "code-mode/src/grpc_session/mod.rs"; name = "deadline";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod deadline;"; target = "code-mode/src/grpc_session/deadline.rs";
      enclosing = [];
      members = [] }
  let mod_generation () : module_decl =
    { source = "code-mode/src/grpc_session/mod.rs"; name = "generation";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod generation;"; target = "code-mode/src/grpc_session/generation.rs";
      enclosing = [];
      members = [] }
  let mod_operations () : module_decl =
    { source = "code-mode/src/grpc_session/mod.rs"; name = "operations";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod operations;"; target = "code-mode/src/grpc_session/operations.rs";
      enclosing = [];
      members = [] }
  let mod_process_metrics () : module_decl =
    { source = "code-mode/src/grpc_session/mod.rs"; name = "process_metrics";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod process_metrics;"; target = "code-mode/src/grpc_session/process_metrics.rs";
      enclosing = [];
      members = [] }
  let mod_reconnect () : module_decl =
    { source = "code-mode/src/grpc_session/mod.rs"; name = "reconnect";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod reconnect;"; target = "code-mode/src/grpc_session/reconnect.rs";
      enclosing = [];
      members = [] }
  let mod_state () : module_decl =
    { source = "code-mode/src/grpc_session/mod.rs"; name = "state";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod state;"; target = "code-mode/src/grpc_session/state.rs";
      enclosing = [];
      members = [] }
  let mod_transport () : module_decl =
    { source = "code-mode/src/grpc_session/mod.rs"; name = "transport";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod transport;"; target = "code-mode/src/grpc_session/transport.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_callbacks ();
    mod_completion ();
    mod_conversion ();
    mod_deadline ();
    mod_generation ();
    mod_operations ();
    mod_process_metrics ();
    mod_reconnect ();
    mod_state ();
    mod_transport ();
  ]
end

module CodeModeSrcGrpcSessionState = struct
  let mod_tests () : module_decl =
    { source = "code-mode/src/grpc_session/state.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"state_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode/src/grpc_session/state_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeSrcLib = struct
  let mod_disabled () : module_decl =
    { source = "code-mode/src/lib.rs"; name = "disabled";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod disabled;"; target = "code-mode/src/disabled.rs";
      enclosing = [];
      members = [] }
  let mod_grpc_session () : module_decl =
    { source = "code-mode/src/lib.rs"; name = "grpc_session";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod grpc_session;"; target = "code-mode/src/grpc_session/mod.rs";
      enclosing = [];
      members = [] }
  let mod_tool_catalog () : module_decl =
    { source = "code-mode/src/lib.rs"; name = "tool_catalog";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_catalog;"; target = "code-mode/src/tool_catalog.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_disabled ();
    mod_grpc_session ();
    mod_tool_catalog ();
  ]
end

module CodeModeSrcToolCatalog = struct
  let mod_tests () : module_decl =
    { source = "code-mode/src/tool_catalog.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tool_catalog_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode/src/tool_catalog_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeHostSrcGrpcConversions = struct
  let mod_tests () : module_decl =
    { source = "code-mode-host/src/grpc/conversions.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"conversions_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-host/src/grpc/conversions_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeHostSrcGrpcMod = struct
  let mod_conversions () : module_decl =
    { source = "code-mode-host/src/grpc/mod.rs"; name = "conversions";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod conversions;"; target = "code-mode-host/src/grpc/conversions.rs";
      enclosing = [];
      members = [] }
  let mod_delegate () : module_decl =
    { source = "code-mode-host/src/grpc/mod.rs"; name = "delegate";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod delegate;"; target = "code-mode-host/src/grpc/delegate.rs";
      enclosing = [];
      members = [] }
  let mod_events () : module_decl =
    { source = "code-mode-host/src/grpc/mod.rs"; name = "events";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod events;"; target = "code-mode-host/src/grpc/events.rs";
      enclosing = [];
      members = [] }
  let mod_routing () : module_decl =
    { source = "code-mode-host/src/grpc/mod.rs"; name = "routing";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod routing;"; target = "code-mode-host/src/grpc/routing.rs";
      enclosing = [];
      members = [] }
  let mod_session () : module_decl =
    { source = "code-mode-host/src/grpc/mod.rs"; name = "session";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod session;"; target = "code-mode-host/src/grpc/session.rs";
      enclosing = [];
      members = [] }
  let mod_validation () : module_decl =
    { source = "code-mode-host/src/grpc/mod.rs"; name = "validation";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod validation;"; target = "code-mode-host/src/grpc/validation.rs";
      enclosing = [];
      members = [] }
  let mod_waits () : module_decl =
    { source = "code-mode-host/src/grpc/mod.rs"; name = "waits";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod waits;"; target = "code-mode-host/src/grpc/waits.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "code-mode-host/src/grpc/mod.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"service_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-host/src/grpc/service_tests.rs";
      enclosing = [];
      members = [] }
  let mod_robustness_tests () : module_decl =
    { source = "code-mode-host/src/grpc/mod.rs"; name = "robustness_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"robustness_tests.rs\"]"];
      header = "mod robustness_tests;"; target = "code-mode-host/src/grpc/robustness_tests.rs";
      enclosing = [];
      members = [] }
  let mod_capacity_tests () : module_decl =
    { source = "code-mode-host/src/grpc/mod.rs"; name = "capacity_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"capacity_tests.rs\"]"];
      header = "mod capacity_tests;"; target = "code-mode-host/src/grpc/capacity_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_conversions ();
    mod_delegate ();
    mod_events ();
    mod_routing ();
    mod_session ();
    mod_validation ();
    mod_waits ();
    mod_tests ();
    mod_robustness_tests ();
    mod_capacity_tests ();
  ]
end

module CodeModeHostSrcLib = struct
  let mod_grpc () : module_decl =
    { source = "code-mode-host/src/lib.rs"; name = "grpc";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod grpc;"; target = "code-mode-host/src/grpc/mod.rs";
      enclosing = [];
      members = [] }
  let mod_grpc_stdio () : module_decl =
    { source = "code-mode-host/src/lib.rs"; name = "grpc_stdio";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod grpc_stdio;"; target = "code-mode-host/src/grpc_stdio.rs";
      enclosing = [];
      members = [] }
  let mod_grpc_transport () : module_decl =
    { source = "code-mode-host/src/lib.rs"; name = "grpc_transport";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod grpc_transport;"; target = "code-mode-host/src/grpc_transport.rs";
      enclosing = [];
      members = [] }
  let mod_process_metrics () : module_decl =
    { source = "code-mode-host/src/lib.rs"; name = "process_metrics";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod process_metrics;"; target = "code-mode-host/src/process_metrics.rs";
      enclosing = [];
      members = [] }
  let mod_transport () : module_decl =
    { source = "code-mode-host/src/lib.rs"; name = "transport";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod transport;"; target = "code-mode-host/src/transport.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_grpc ();
    mod_grpc_stdio ();
    mod_grpc_transport ();
    mod_process_metrics ();
    mod_transport ();
  ]
end

module CodeModeHostSrcTransport = struct
  let mod_tests () : module_decl =
    { source = "code-mode-host/src/transport.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"transport_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-host/src/transport_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeHostTestsCapacity = struct
  let mod_host () : module_decl =
    { source = "code-mode-host/tests/capacity.rs"; name = "host";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"support/host.rs\"]"];
      header = "mod host;"; target = "code-mode-host/tests/support/host.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_host ();
  ]
end

module CodeModeHostTestsGrpc = struct
  let mod_admission_tests () : module_decl =
    { source = "code-mode-host/tests/grpc.rs"; name = "admission_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"grpc/admission_tests.rs\"]"];
      header = "mod admission_tests;"; target = "code-mode-host/tests/grpc/admission_tests.rs";
      enclosing = [];
      members = [] }
  let mod_host () : module_decl =
    { source = "code-mode-host/tests/grpc.rs"; name = "host";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"support/host.rs\"]"];
      header = "mod host;"; target = "code-mode-host/tests/support/host.rs";
      enclosing = [];
      members = [] }
  let mod_image_cancellation_tests () : module_decl =
    { source = "code-mode-host/tests/grpc.rs"; name = "image_cancellation_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"grpc/image_cancellation_tests.rs\"]"];
      header = "mod image_cancellation_tests;"; target = "code-mode-host/tests/grpc/image_cancellation_tests.rs";
      enclosing = [];
      members = [] }
  let mod_large_tool_delegate () : module_decl =
    { source = "code-mode-host/tests/grpc.rs"; name = "large_tool_delegate";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"support/large_tool_delegate.rs\"]"];
      header = "mod large_tool_delegate;"; target = "code-mode-host/tests/support/large_tool_delegate.rs";
      enclosing = [];
      members = [] }
  let mod_network_policy_tests () : module_decl =
    { source = "code-mode-host/tests/grpc.rs"; name = "network_policy_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"grpc/network_policy_tests.rs\"]"];
      header = "mod network_policy_tests;"; target = "code-mode-host/tests/grpc/network_policy_tests.rs";
      enclosing = [];
      members = [] }
  let mod_process_metrics_tests () : module_decl =
    { source = "code-mode-host/tests/grpc.rs"; name = "process_metrics_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"grpc/process_metrics_tests.rs\"]"];
      header = "mod process_metrics_tests;"; target = "code-mode-host/tests/grpc/process_metrics_tests.rs";
      enclosing = [];
      members = [] }
  let mod_recording_delegate () : module_decl =
    { source = "code-mode-host/tests/grpc.rs"; name = "recording_delegate";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"support/recording_delegate.rs\"]"];
      header = "mod recording_delegate;"; target = "code-mode-host/tests/support/recording_delegate.rs";
      enclosing = [];
      members = [] }
  let mod_session_recovery_tests () : module_decl =
    { source = "code-mode-host/tests/grpc.rs"; name = "session_recovery_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"grpc/session_recovery_tests.rs\"]"];
      header = "mod session_recovery_tests;"; target = "code-mode-host/tests/grpc/session_recovery_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_admission_tests ();
    mod_host ();
    mod_image_cancellation_tests ();
    mod_large_tool_delegate ();
    mod_network_policy_tests ();
    mod_process_metrics_tests ();
    mod_recording_delegate ();
    mod_session_recovery_tests ();
  ]
end

module CodeModeHostTestsGrpcNotifications = struct
  let mod_host () : module_decl =
    { source = "code-mode-host/tests/grpc_notifications.rs"; name = "host";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"support/host.rs\"]"];
      header = "mod host;"; target = "code-mode-host/tests/support/host.rs";
      enclosing = [];
      members = [] }
  let mod_recording_delegate () : module_decl =
    { source = "code-mode-host/tests/grpc_notifications.rs"; name = "recording_delegate";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"support/recording_delegate.rs\"]"];
      header = "mod recording_delegate;"; target = "code-mode-host/tests/support/recording_delegate.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_host ();
    mod_recording_delegate ();
  ]
end

module CodeModeHostTestsGrpcTcp = struct
  let mod_host () : module_decl =
    { source = "code-mode-host/tests/grpc_tcp.rs"; name = "host";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"support/host.rs\"]"];
      header = "mod host;"; target = "code-mode-host/tests/support/host.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_host ();
  ]
end

module CodeModeHostTestsGrpcTiming = struct
  let mod_host () : module_decl =
    { source = "code-mode-host/tests/grpc_timing.rs"; name = "host";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"support/host.rs\"]"];
      header = "mod host;"; target = "code-mode-host/tests/support/host.rs";
      enclosing = [];
      members = [] }
  let mod_recording_delegate () : module_decl =
    { source = "code-mode-host/tests/grpc_timing.rs"; name = "recording_delegate";
      visibility = "private"; kind = File;
      attributes = ["#[expect(dead_code, reason = \"Other suites use the shared cell_id helper.\")]"; "#[path = \"support/recording_delegate.rs\"]"];
      header = "mod recording_delegate;"; target = "code-mode-host/tests/support/recording_delegate.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_host ();
    mod_recording_delegate ();
  ]
end

module CodeModeHostTestsSettled = struct
  let mod_host () : module_decl =
    { source = "code-mode-host/tests/settled.rs"; name = "host";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"support/host.rs\"]"];
      header = "mod host;"; target = "code-mode-host/tests/support/host.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_host ();
  ]
end

module CodeModeHostTestsStdio = struct
  let mod_recording_delegate () : module_decl =
    { source = "code-mode-host/tests/stdio.rs"; name = "recording_delegate";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"support/recording_delegate.rs\"]"];
      header = "mod recording_delegate;"; target = "code-mode-host/tests/support/recording_delegate.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_recording_delegate ();
  ]
end

module CodeModeProtocolSrcDescription = struct
  let mod_description_override_tests () : module_decl =
    { source = "code-mode-protocol/src/description.rs"; name = "description_override_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"description_override_tests.rs\"]"];
      header = "mod description_override_tests;"; target = "code-mode-protocol/src/description_override_tests.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "code-mode-protocol/src/description.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::CodeModeToolKind"; "use super::DeferredToolDiscovery";
        "use super::ImageDetailVisibility"; "use super::ParsedExecSource";
        "use super::SchemaComposition"; "use super::ToolDefinition";
        "use super::ToolNamespaceDescription"; "use super::augment_tool_definition";
        "use super::build_exec_tool_description_and_definitions";
        "use super::normalize_code_mode_identifier"; "use super::parse_exec_source";
        "use codex_protocol::ToolName"; "use pretty_assertions::assert_eq";
        "use serde_json::Value as JsonValue"; "use serde_json::json";
        "use std::collections::BTreeMap"; "fn mcp_call_tool_result_schema";
        "fn parse_exec_source_without_pragma"; "fn parse_exec_source_with_pragma";
        "fn normalize_identifier_rewrites_invalid_characters";
        "fn augment_tool_definition_appends_typed_declaration";
        "fn augment_tool_definition_includes_property_descriptions_as_comments";
        "fn code_mode_types_structured_content_result_refs";
        "fn code_mode_only_description_includes_nested_tools";
        "fn exec_description_mentions_timeout_helpers";
        "fn code_mode_only_definitions_match_full_description";
        "fn code_mode_only_description_omits_empty_namespace_sections";
        "fn code_mode_only_description_renders_shared_mcp_types_once";
        "fn code_mode_only_description_renders_shared_mcp_types_for_deferred_tools";
        "fn exec_description_preserves_discovery_guidance_across_catalog_changes"] }
  let all = [
    mod_description_override_tests ();
    mod_tests ();
  ]
end

module CodeModeProtocolSrcJsonSchemaTypes = struct
  let mod_type_expression () : module_decl =
    { source = "code-mode-protocol/src/json_schema_types.rs"; name = "type_expression";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod type_expression;"; target = "code-mode-protocol/src/json_schema_types/type_expression.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "code-mode-protocol/src/json_schema_types.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"json_schema_types_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-protocol/src/json_schema_types_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_type_expression ();
    mod_tests ();
  ]
end

module CodeModeProtocolSrcLib = struct
  let mod_catalog () : module_decl =
    { source = "code-mode-protocol/src/lib.rs"; name = "catalog";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod catalog;"; target = "code-mode-protocol/src/catalog.rs";
      enclosing = [];
      members = [] }
  let mod_description () : module_decl =
    { source = "code-mode-protocol/src/lib.rs"; name = "description";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod description;"; target = "code-mode-protocol/src/description.rs";
      enclosing = [];
      members = [] }
  let mod_grpc () : module_decl =
    { source = "code-mode-protocol/src/lib.rs"; name = "grpc";
      visibility = "pub"; kind = File;
      attributes = [];
      header = "pub mod grpc;"; target = "code-mode-protocol/src/grpc/mod.rs";
      enclosing = [];
      members = [] }
  let mod_host () : module_decl =
    { source = "code-mode-protocol/src/lib.rs"; name = "host";
      visibility = "pub"; kind = File;
      attributes = [];
      header = "pub mod host;"; target = "code-mode-protocol/src/host.rs";
      enclosing = [];
      members = [] }
  let mod_json_schema_types () : module_decl =
    { source = "code-mode-protocol/src/lib.rs"; name = "json_schema_types";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod json_schema_types;"; target = "code-mode-protocol/src/json_schema_types.rs";
      enclosing = [];
      members = [] }
  let mod_process_metrics () : module_decl =
    { source = "code-mode-protocol/src/lib.rs"; name = "process_metrics";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod process_metrics;"; target = "code-mode-protocol/src/process_metrics.rs";
      enclosing = [];
      members = [] }
  let mod_response () : module_decl =
    { source = "code-mode-protocol/src/lib.rs"; name = "response";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod response;"; target = "code-mode-protocol/src/response.rs";
      enclosing = [];
      members = [] }
  let mod_runtime () : module_decl =
    { source = "code-mode-protocol/src/lib.rs"; name = "runtime";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod runtime;"; target = "code-mode-protocol/src/runtime.rs";
      enclosing = [];
      members = [] }
  let mod_session () : module_decl =
    { source = "code-mode-protocol/src/lib.rs"; name = "session";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod session;"; target = "code-mode-protocol/src/session.rs";
      enclosing = [];
      members = [] }
  let mod_shared_catalog () : module_decl =
    { source = "code-mode-protocol/src/lib.rs"; name = "shared_catalog";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod shared_catalog;"; target = "code-mode-protocol/src/shared_catalog.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_catalog ();
    mod_description ();
    mod_grpc ();
    mod_host ();
    mod_json_schema_types ();
    mod_process_metrics ();
    mod_response ();
    mod_runtime ();
    mod_session ();
    mod_shared_catalog ();
  ]
end

module CodeModeProtocolSrcRuntime = struct
  let mod_tests () : module_decl =
    { source = "code-mode-protocol/src/runtime.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"runtime_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-protocol/src/runtime_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeProtocolSrcSession = struct
  let mod_tests () : module_decl =
    { source = "code-mode-protocol/src/session.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"session_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-protocol/src/session_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcCellActorCallbacks = struct
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/cell_actor/callbacks.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"callbacks_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/cell_actor/callbacks_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcCellActorMod = struct
  let mod_callbacks () : module_decl =
    { source = "code-mode-runtime/src/cell_actor/mod.rs"; name = "callbacks";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod callbacks;"; target = "code-mode-runtime/src/cell_actor/callbacks.rs";
      enclosing = [];
      members = [] }
  let mod_conversions () : module_decl =
    { source = "code-mode-runtime/src/cell_actor/mod.rs"; name = "conversions";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod conversions;"; target = "code-mode-runtime/src/cell_actor/conversions.rs";
      enclosing = [];
      members = [] }
  let mod_types () : module_decl =
    { source = "code-mode-runtime/src/cell_actor/mod.rs"; name = "types";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod types;"; target = "code-mode-runtime/src/cell_actor/types.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/cell_actor/mod.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/cell_actor/tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_callbacks ();
    mod_conversions ();
    mod_types ();
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcLib = struct
  let mod_cell_actor () : module_decl =
    { source = "code-mode-runtime/src/lib.rs"; name = "cell_actor";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod cell_actor;"; target = "code-mode-runtime/src/cell_actor/mod.rs";
      enclosing = [];
      members = [] }
  let mod_output () : module_decl =
    { source = "code-mode-runtime/src/lib.rs"; name = "output";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod output;"; target = "code-mode-runtime/src/output/mod.rs";
      enclosing = [];
      members = [] }
  let mod_runtime () : module_decl =
    { source = "code-mode-runtime/src/lib.rs"; name = "runtime";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod runtime;"; target = "code-mode-runtime/src/runtime/mod.rs";
      enclosing = [];
      members = [] }
  let mod_service () : module_decl =
    { source = "code-mode-runtime/src/lib.rs"; name = "service";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod service;"; target = "code-mode-runtime/src/service.rs";
      enclosing = [];
      members = [] }
  let mod_session_runtime () : module_decl =
    { source = "code-mode-runtime/src/lib.rs"; name = "session_runtime";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod session_runtime;"; target = "code-mode-runtime/src/session_runtime/mod.rs";
      enclosing = [];
      members = [] }
  let mod_ui () : module_decl =
    { source = "code-mode-runtime/src/lib.rs"; name = "ui";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ui;"; target = "code-mode-runtime/src/ui/mod.rs";
      enclosing = [];
      members = [] }
  let mod_v8_init () : module_decl =
    { source = "code-mode-runtime/src/lib.rs"; name = "v8_init";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod v8_init;"; target = "code-mode-runtime/src/v8_init.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_cell_actor ();
    mod_output ();
    mod_runtime ();
    mod_service ();
    mod_session_runtime ();
    mod_ui ();
    mod_v8_init ();
  ]
end

module CodeModeRuntimeSrcOutputMod = struct
  let mod_output_collection () : module_decl =
    { source = "code-mode-runtime/src/output/mod.rs"; name = "output_collection";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod output_collection;"; target = "code-mode-runtime/src/output/output_collection.rs";
      enclosing = [];
      members = [] }
  let mod_output_render () : module_decl =
    { source = "code-mode-runtime/src/output/mod.rs"; name = "output_render";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod output_render;"; target = "code-mode-runtime/src/output/output_render.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_output_collection ();
    mod_output_render ();
  ]
end

module CodeModeRuntimeSrcOutputOutputCollection = struct
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/output/output_collection.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"output_collection_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/output/output_collection_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcOutputOutputRender = struct
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/output/output_render.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"output_render_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/output/output_render_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcRuntimeCallbacks = struct
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/runtime/callbacks.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"callbacks_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/runtime/callbacks_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcRuntimeEventChannel = struct
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/runtime/event_channel.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"event_channel_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/runtime/event_channel_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcRuntimeMcpResult = struct
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/runtime/mcp_result.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"mcp_result_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/runtime/mcp_result_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcRuntimeMod = struct
  let mod_audio () : module_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs"; name = "audio";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod audio;"; target = "code-mode-runtime/src/runtime/audio.rs";
      enclosing = [];
      members = [] }
  let mod_callbacks () : module_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs"; name = "callbacks";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod callbacks;"; target = "code-mode-runtime/src/runtime/callbacks.rs";
      enclosing = [];
      members = [] }
  let mod_event_channel () : module_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs"; name = "event_channel";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod event_channel;"; target = "code-mode-runtime/src/runtime/event_channel.rs";
      enclosing = [];
      members = [] }
  let mod_globals () : module_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs"; name = "globals";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod globals;"; target = "code-mode-runtime/src/runtime/globals.rs";
      enclosing = [];
      members = [] }
  let mod_mcp_result () : module_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs"; name = "mcp_result";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod mcp_result;"; target = "code-mode-runtime/src/runtime/mcp_result.rs";
      enclosing = [];
      members = [] }
  let mod_module_loader () : module_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs"; name = "module_loader";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod module_loader;"; target = "code-mode-runtime/src/runtime/module_loader.rs";
      enclosing = [];
      members = [] }
  let mod_timers () : module_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs"; name = "timers";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod timers;"; target = "code-mode-runtime/src/runtime/timers.rs";
      enclosing = [];
      members = [] }
  let mod_value () : module_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs"; name = "value";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod value;"; target = "code-mode-runtime/src/runtime/value.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/runtime/mod.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use std::collections::HashMap"; "use std::time::Duration";
        "use pretty_assertions::assert_eq"; "use tokio::sync::mpsc"; "use super::CreateCellRequest";
        "use super::PendingRuntimeMode"; "use super::RuntimeCommand";
        "use super::RuntimeControlCommand"; "use super::RuntimeEvent"; "use super::spawn_runtime";
        "use super::spawn_supervised_runtime_thread"; "use crate::session_runtime::OutputItem";
        "fn execute_request"; "fn linked_v8_has_sandbox_enabled";
        "fn runtime_thread_panic_before_initialization_is_reported_directly";
        "fn runtime_thread_panic_is_forwarded_without_owner_supervision";
        "fn terminate_execution_stops_javascript";
        "fn pending_mode_freezes_runtime_commands_until_resume";
        "fn timers_release_tasks_when_cleared_or_the_cell_finishes"] }
  let all = [
    mod_audio ();
    mod_callbacks ();
    mod_event_channel ();
    mod_globals ();
    mod_mcp_result ();
    mod_module_loader ();
    mod_timers ();
    mod_value ();
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcRuntimeModuleLoader = struct
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/runtime/module_loader.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"module_loader_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/runtime/module_loader_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcService = struct
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/service.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"service_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/service_tests.rs";
      enclosing = [];
      members = [] }
  let mod_contract_tests () : module_decl =
    { source = "code-mode-runtime/src/service.rs"; name = "contract_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"service_contract_tests.rs\"]"];
      header = "mod contract_tests;"; target = "code-mode-runtime/src/service_contract_tests.rs";
      enclosing = [];
      members = [] }
  let mod_output_collection_tests () : module_decl =
    { source = "code-mode-runtime/src/service.rs"; name = "output_collection_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"service_output_collection_tests.rs\"]"];
      header = "mod output_collection_tests;"; target = "code-mode-runtime/src/service_output_collection_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
    mod_contract_tests ();
    mod_output_collection_tests ();
  ]
end

module CodeModeRuntimeSrcServiceTests = struct
  let mod_audio_tests () : module_decl =
    { source = "code-mode-runtime/src/service_tests.rs"; name = "audio_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"service_audio_tests.rs\"]"];
      header = "mod audio_tests;"; target = "code-mode-runtime/src/service_audio_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_audio_tests ();
  ]
end

module CodeModeRuntimeSrcSessionRuntimeMod = struct
  let mod_types () : module_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; name = "types";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod types;"; target = "code-mode-runtime/src/session_runtime/types.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/session_runtime/tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_types ();
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcUiMod = struct
  let mod_engine () : module_decl =
    { source = "code-mode-runtime/src/ui/mod.rs"; name = "engine";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod engine;"; target = "code-mode-runtime/src/ui/engine.rs";
      enclosing = [];
      members = [] }
  let mod_failures () : module_decl =
    { source = "code-mode-runtime/src/ui/mod.rs"; name = "failures";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod failures;"; target = "code-mode-runtime/src/ui/failures.rs";
      enclosing = [];
      members = [] }
  let mod_transport () : module_decl =
    { source = "code-mode-runtime/src/ui/mod.rs"; name = "transport";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod transport;"; target = "code-mode-runtime/src/ui/transport.rs";
      enclosing = [];
      members = [] }
  let mod_watchdog () : module_decl =
    { source = "code-mode-runtime/src/ui/mod.rs"; name = "watchdog";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod watchdog;"; target = "code-mode-runtime/src/ui/watchdog.rs";
      enclosing = [];
      members = [] }
  let mod_workers () : module_decl =
    { source = "code-mode-runtime/src/ui/mod.rs"; name = "workers";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod workers;"; target = "code-mode-runtime/src/ui/workers.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_engine ();
    mod_failures ();
    mod_transport ();
    mod_watchdog ();
    mod_workers ();
  ]
end

module CodeModeRuntimeSrcUiTransport = struct
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/ui/transport.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"transport_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/ui/transport_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcUiWatchdog = struct
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/ui/watchdog.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"watchdog_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/ui/watchdog_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodeModeRuntimeSrcUiWorkers = struct
  let mod_tests () : module_decl =
    { source = "code-mode-runtime/src/ui/workers.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"workers_tests.rs\"]"];
      header = "mod tests;"; target = "code-mode-runtime/src/ui/workers_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

let all_decls =
  List.concat [
    CodeModeSrcGrpcSessionCallbacks.all;
    CodeModeSrcGrpcSessionCompletion.all;
    CodeModeSrcGrpcSessionConversion.all;
    CodeModeSrcGrpcSessionDeadline.all;
    CodeModeSrcGrpcSessionGeneration.all;
    CodeModeSrcGrpcSessionMod.all;
    CodeModeSrcGrpcSessionState.all;
    CodeModeSrcLib.all;
    CodeModeSrcToolCatalog.all;
    CodeModeHostSrcGrpcConversions.all;
    CodeModeHostSrcGrpcMod.all;
    CodeModeHostSrcLib.all;
    CodeModeHostSrcTransport.all;
    CodeModeHostTestsCapacity.all;
    CodeModeHostTestsGrpc.all;
    CodeModeHostTestsGrpcNotifications.all;
    CodeModeHostTestsGrpcTcp.all;
    CodeModeHostTestsGrpcTiming.all;
    CodeModeHostTestsSettled.all;
    CodeModeHostTestsStdio.all;
    CodeModeProtocolSrcDescription.all;
    CodeModeProtocolSrcJsonSchemaTypes.all;
    CodeModeProtocolSrcLib.all;
    CodeModeProtocolSrcRuntime.all;
    CodeModeProtocolSrcSession.all;
    CodeModeRuntimeSrcCellActorCallbacks.all;
    CodeModeRuntimeSrcCellActorMod.all;
    CodeModeRuntimeSrcLib.all;
    CodeModeRuntimeSrcOutputMod.all;
    CodeModeRuntimeSrcOutputOutputCollection.all;
    CodeModeRuntimeSrcOutputOutputRender.all;
    CodeModeRuntimeSrcRuntimeCallbacks.all;
    CodeModeRuntimeSrcRuntimeEventChannel.all;
    CodeModeRuntimeSrcRuntimeMcpResult.all;
    CodeModeRuntimeSrcRuntimeMod.all;
    CodeModeRuntimeSrcRuntimeModuleLoader.all;
    CodeModeRuntimeSrcService.all;
    CodeModeRuntimeSrcServiceTests.all;
    CodeModeRuntimeSrcSessionRuntimeMod.all;
    CodeModeRuntimeSrcUiMod.all;
    CodeModeRuntimeSrcUiTransport.all;
    CodeModeRuntimeSrcUiWatchdog.all;
    CodeModeRuntimeSrcUiWorkers.all;
  ]
let total_members = total_members_of all_decls
