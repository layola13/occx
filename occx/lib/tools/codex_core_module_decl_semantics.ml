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
   module bodies the core/tools and core/unified_exec share
   (170 occurrences) semantic 1:1: each declaration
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
let bodied_occurrences = 170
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


module CoreSrcToolsApprovals = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/approvals.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(all(test, unix))]"; "#[path = \"approvals_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/approvals_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsCodeModeDelegate = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/code_mode/delegate.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"delegate_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/code_mode/delegate_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsCodeModeExecuteHandler = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/code_mode/execute_handler.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"execute_handler_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/code_mode/execute_handler_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsCodeModeExecuteSpec = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/code_mode/execute_spec.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq";
        "fn create_code_mode_tool_matches_expected_spec"] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsCodeModeMod = struct
  let mod_delegate () : module_decl =
    { source = "core/src/tools/code_mode/mod.rs"; name = "delegate";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod delegate;"; target = "core/src/tools/code_mode/delegate.rs";
      enclosing = [];
      members = [] }
  let mod_execute_handler () : module_decl =
    { source = "core/src/tools/code_mode/mod.rs"; name = "execute_handler";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod execute_handler;"; target = "core/src/tools/code_mode/execute_handler.rs";
      enclosing = [];
      members = [] }
  let mod_execute_spec () : module_decl =
    { source = "core/src/tools/code_mode/mod.rs"; name = "execute_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod execute_spec;"; target = "core/src/tools/code_mode/execute_spec.rs";
      enclosing = [];
      members = [] }
  let mod_output () : module_decl =
    { source = "core/src/tools/code_mode/mod.rs"; name = "output";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod output;"; target = "core/src/tools/code_mode/output.rs";
      enclosing = [];
      members = [] }
  let mod_response_adapter () : module_decl =
    { source = "core/src/tools/code_mode/mod.rs"; name = "response_adapter";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod response_adapter;"; target = "core/src/tools/code_mode/response_adapter.rs";
      enclosing = [];
      members = [] }
  let mod_telemetry () : module_decl =
    { source = "core/src/tools/code_mode/mod.rs"; name = "telemetry";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod telemetry;"; target = "core/src/tools/code_mode/telemetry.rs";
      enclosing = [];
      members = [] }
  let mod_tool_definitions () : module_decl =
    { source = "core/src/tools/code_mode/mod.rs"; name = "tool_definitions";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_definitions;"; target = "core/src/tools/code_mode/tool_definitions.rs";
      enclosing = [];
      members = [] }
  let mod_wait_handler () : module_decl =
    { source = "core/src/tools/code_mode/mod.rs"; name = "wait_handler";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod wait_handler;"; target = "core/src/tools/code_mode/wait_handler.rs";
      enclosing = [];
      members = [] }
  let mod_wait_spec () : module_decl =
    { source = "core/src/tools/code_mode/mod.rs"; name = "wait_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod wait_spec;"; target = "core/src/tools/code_mode/wait_spec.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "core/src/tools/code_mode/mod.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use std::collections::BTreeMap"; "use std::sync::Arc";
        "use super::build_nested_tool_payload"; "use super::truncate_code_mode_result";
        "use crate::session::step_context::StepContext";
        "use crate::session::tests::make_session_and_context";
        "use crate::tools::context::ToolPayload"; "use crate::tools::registry::ToolRegistry";
        "use crate::tools::router::ToolRouter"; "use crate::turn_diff_tracker::TurnDiffTracker";
        "use codex_code_mode::CodeModeToolKind";
        "use codex_protocol::models::FunctionCallOutputContentItem";
        "use codex_protocol::openai_models::ToolMode"; "use codex_tools::ToolName";
        "use serde_json::json"; "fn turn_worker_uses_step_router_mode_instead_of_admitted_turn";
        "fn build_nested_tool_payload_uses_function_kind";
        "fn build_nested_tool_payload_uses_freeform_kind";
        "fn truncated_text_output_starts_with_warning"; "fn over_budget_audio_output_is_omitted"] }
  let all = [
    mod_delegate ();
    mod_execute_handler ();
    mod_execute_spec ();
    mod_output ();
    mod_response_adapter ();
    mod_telemetry ();
    mod_tool_definitions ();
    mod_wait_handler ();
    mod_wait_spec ();
    mod_tests ();
  ]
end

module CoreSrcToolsCodeModeOutput = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/code_mode/output.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"output_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/code_mode/output_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsCodeModeWaitSpec = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/code_mode/wait_spec.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq";
        "fn create_wait_tool_matches_expected_spec"] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsContext = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/context.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"context_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/context_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsEvents = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/events.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*";
        "use crate::session::tests::make_session_and_context_with_dynamic_tools_and_rx";
        "use crate::turn_diff_tracker::TurnDiffTracker"; "use codex_exec_server::LOCAL_FS";
        "use codex_protocol::error::CodexErr"; "use codex_protocol::error::SandboxErr";
        "use codex_protocol::exec_output::ExecToolCallOutput";
        "use codex_protocol::items::TurnItem"; "use codex_protocol::protocol::PatchApplyStatus";
        "use codex_utils_path_uri::PathUri"; "use std::sync::Arc"; "use tempfile::tempdir";
        "use tokio::sync::Mutex"; "fn assert_failed_apply_patch_tracks_committed_delta";
        "fn denied_apply_patch_tracks_committed_delta";
        "fn rejected_apply_patch_tracks_committed_delta"; "fn net_zero_patch_emits_empty_turn_diff";
        "fn invalidation_emits_empty_turn_diff"] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsExecutedToolCallsRequestMetadata = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"request_metadata_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/executed_tool_calls/request_metadata_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsExecutedToolCallsSeenIds = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"seen_ids_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/executed_tool_calls/seen_ids_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsExecutedToolCalls = struct
  let mod_direct_tests () : module_decl =
    { source = "core/src/tools/executed_tool_calls.rs"; name = "direct_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"executed_tool_calls_direct_tests.rs\"]"];
      header = "mod direct_tests;"; target = "core/src/tools/executed_tool_calls_direct_tests.rs";
      enclosing = [];
      members = [] }
  let mod_request_metadata () : module_decl =
    { source = "core/src/tools/executed_tool_calls.rs"; name = "request_metadata";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod request_metadata;"; target = "core/src/tools/executed_tool_calls/request_metadata.rs";
      enclosing = [];
      members = [] }
  let mod_seen_ids () : module_decl =
    { source = "core/src/tools/executed_tool_calls.rs"; name = "seen_ids";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod seen_ids;"; target = "core/src/tools/executed_tool_calls/seen_ids.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_direct_tests ();
    mod_request_metadata ();
    mod_seen_ids ();
  ]
end

module CoreSrcToolsHandlersApplyPatch = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/apply_patch.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"apply_patch_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/apply_patch_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersApplyPatchSpec = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/apply_patch_spec.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"apply_patch_spec_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/apply_patch_spec_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersDynamic = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/dynamic.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"dynamic_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/dynamic_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersExtensionTools = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/extension_tools.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use std::sync::Arc"; "use codex_extension_items::ExtensionItem";
        "use codex_extension_items::image_generation::GeneratedImageRef";
        "use codex_extension_items::image_generation::ImageGenerationItem";
        "use codex_extension_items::web_search::WebSearchItem";
        "use codex_protocol::items::TurnItem"; "use codex_protocol::models::ContentItem";
        "use codex_protocol::models::ResponseItem"; "use codex_protocol::protocol::EventMsg";
        "use codex_protocol::protocol::ImageGenerationBeginEvent";
        "use codex_protocol::protocol::ImageGenerationEndEvent";
        "use codex_tools::ExtensionTurnItem";
        "use codex_tools::ToolCallSource as ExtensionToolCallSource";
        "use codex_utils_absolute_path::test_support::PathExt";
        "use codex_utils_absolute_path::test_support::test_path_buf";
        "use codex_utils_path_uri::PathUri";
        "use core_test_support::responses::strip_response_item_id";
        "use core_test_support::responses::strip_response_item_ids";
        "use pretty_assertions::assert_eq"; "use serde_json::json"; "use tokio::sync::Mutex";
        "use super::CoreTurnItemEmitter"; "use super::ExtensionToolAdapter";
        "use crate::session::step_context::StepContext";
        "use crate::tools::context::ToolCallSource"; "use crate::tools::context::ToolInvocation";
        "use crate::tools::context::ToolPayload"; "use crate::tools::hook_names::HookToolName";
        "use crate::tools::registry::CoreToolRuntime";
        "use crate::tools::registry::PostToolUsePayload";
        "use crate::tools::registry::PreToolUsePayload";
        "use crate::turn_diff_tracker::TurnDiffTracker"; "struct StubExtensionExecutor";
        "impl codex_extension_api::ToolExecutor for StubExtensionExecutor";
        "struct CapturingExtensionExecutor";
        "impl codex_extension_api::ToolExecutor for CapturingExtensionExecutor";
        "impl CapturingExtensionExecutor"; "fn function_extensions_reject_custom_payloads";
        "fn exposes_generic_hook_payloads";
        "fn passes_step_node_repl_flag_and_scoped_turn_item_emitter_to_extension_call";
        "fn image_generation_publication_preserves_extension_saved_path"] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersListAvailablePluginsToInstall = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use codex_tools::DiscoverableToolType";
        "use pretty_assertions::assert_eq"; "fn result_truncates_candidate_descriptions"] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersListAvailablePluginsToInstallSpec = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/list_available_plugins_to_install_spec.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq";
        "fn create_list_available_plugins_to_install_tool_uses_expected_wire_shape"] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersMcp = struct
  let mod_search_tests () : module_decl =
    { source = "core/src/tools/handlers/mcp.rs"; name = "search_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"mcp_search_tests.rs\"]"];
      header = "mod search_tests;"; target = "core/src/tools/handlers/mcp_search_tests.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/mcp.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use crate::session::step_context::StepContext";
        "use crate::session::tests::make_session_and_context";
        "use crate::tools::context::ToolCallSource"; "use crate::tools::hook_names::HookToolName";
        "use crate::tools::registry::PostToolUsePayload";
        "use crate::tools::registry::PreToolUsePayload";
        "use crate::turn_diff_tracker::TurnDiffTracker"; "use codex_features::Feature";
        "use pretty_assertions::assert_eq"; "use serde_json::json"; "use std::time::Duration";
        "use tokio::sync::Mutex";
        "fn mcp_pre_tool_use_payload_uses_prefixed_tool_name_and_raw_args";
        "fn mcp_pre_tool_use_payload_keeps_builtin_like_tool_names_namespaced";
        "fn mcp_updated_input_rewrites_builtin_like_tool_names_as_mcp";
        "fn mcp_post_tool_use_payload_uses_prefixed_tool_name_args_and_result";
        "fn mcp_code_mode_definitions_are_cached_lazily";
        "fn mcp_read_only_hint_supports_parallel_calls_without_server_opt_in";
        "fn mcp_parallel_calls_require_read_only_hint_or_server_opt_in"; "fn tool_info"] }
  let all = [
    mod_search_tests ();
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersMcpResource = struct
  let mod_list_mcp_resource_templates () : module_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs"; name = "list_mcp_resource_templates";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod list_mcp_resource_templates;"; target = "core/src/tools/handlers/mcp_resource/list_mcp_resource_templates.rs";
      enclosing = [];
      members = [] }
  let mod_list_mcp_resources () : module_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs"; name = "list_mcp_resources";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod list_mcp_resources;"; target = "core/src/tools/handlers/mcp_resource/list_mcp_resources.rs";
      enclosing = [];
      members = [] }
  let mod_read_mcp_resource () : module_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs"; name = "read_mcp_resource";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod read_mcp_resource;"; target = "core/src/tools/handlers/mcp_resource/read_mcp_resource.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/mcp_resource.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"mcp_resource_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/mcp_resource_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_list_mcp_resource_templates ();
    mod_list_mcp_resources ();
    mod_read_mcp_resource ();
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersMcpResourceSpec = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/mcp_resource_spec.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"mcp_resource_spec_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/mcp_resource_spec_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersMod = struct
  let mod_apply_patch () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "apply_patch";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod apply_patch;"; target = "core/src/tools/handlers/apply_patch.rs";
      enclosing = [];
      members = [] }
  let mod_apply_patch_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "apply_patch_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod apply_patch_spec;"; target = "core/src/tools/handlers/apply_patch_spec.rs";
      enclosing = [];
      members = [] }
  let mod_config () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "config";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod config;"; target = "core/src/tools/handlers/config.rs";
      enclosing = [];
      members = [] }
  let mod_current_time () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "current_time";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod current_time;"; target = "core/src/tools/handlers/current_time.rs";
      enclosing = [];
      members = [] }
  let mod_dynamic () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "dynamic";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod dynamic;"; target = "core/src/tools/handlers/dynamic.rs";
      enclosing = [];
      members = [] }
  let mod_environment_info () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "environment_info";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod environment_info;"; target = "core/src/tools/handlers/environment_info.rs";
      enclosing = [];
      members = [] }
  let mod_extension_tools () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "extension_tools";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod extension_tools;"; target = "core/src/tools/handlers/extension_tools.rs";
      enclosing = [];
      members = [] }
  let mod_get_additional_context () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "get_additional_context";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod get_additional_context;"; target = "core/src/tools/handlers/get_additional_context.rs";
      enclosing = [];
      members = [] }
  let mod_get_context_remaining () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "get_context_remaining";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod get_context_remaining;"; target = "core/src/tools/handlers/get_context_remaining.rs";
      enclosing = [];
      members = [] }
  let mod_get_context_remaining_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "get_context_remaining_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod get_context_remaining_spec;"; target = "core/src/tools/handlers/get_context_remaining_spec.rs";
      enclosing = [];
      members = [] }
  let mod_list_agent_models () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "list_agent_models";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod list_agent_models;"; target = "core/src/tools/handlers/list_agent_models.rs";
      enclosing = [];
      members = [] }
  let mod_list_available_plugins_to_install () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "list_available_plugins_to_install";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod list_available_plugins_to_install;"; target = "core/src/tools/handlers/list_available_plugins_to_install.rs";
      enclosing = [];
      members = [] }
  let mod_list_available_plugins_to_install_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "list_available_plugins_to_install_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod list_available_plugins_to_install_spec;"; target = "core/src/tools/handlers/list_available_plugins_to_install_spec.rs";
      enclosing = [];
      members = [] }
  let mod_mcp () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "mcp";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod mcp;"; target = "core/src/tools/handlers/mcp.rs";
      enclosing = [];
      members = [] }
  let mod_mcp_resource () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "mcp_resource";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod mcp_resource;"; target = "core/src/tools/handlers/mcp_resource.rs";
      enclosing = [];
      members = [] }
  let mod_mcp_resource_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "mcp_resource_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod mcp_resource_spec;"; target = "core/src/tools/handlers/mcp_resource_spec.rs";
      enclosing = [];
      members = [] }
  let mod_multi_agents () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "multi_agents";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod multi_agents;"; target = "core/src/tools/handlers/multi_agents.rs";
      enclosing = [];
      members = [] }
  let mod_multi_agents_common () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "multi_agents_common";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod multi_agents_common;"; target = "core/src/tools/handlers/multi_agents_common.rs";
      enclosing = [];
      members = [] }
  let mod_multi_agents_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "multi_agents_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod multi_agents_spec;"; target = "core/src/tools/handlers/multi_agents_spec.rs";
      enclosing = [];
      members = [] }
  let mod_multi_agents_v2 () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "multi_agents_v2";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod multi_agents_v2;"; target = "core/src/tools/handlers/multi_agents_v2.rs";
      enclosing = [];
      members = [] }
  let mod_new_context_window () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "new_context_window";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod new_context_window;"; target = "core/src/tools/handlers/new_context_window.rs";
      enclosing = [];
      members = [] }
  let mod_new_context_window_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "new_context_window_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod new_context_window_spec;"; target = "core/src/tools/handlers/new_context_window_spec.rs";
      enclosing = [];
      members = [] }
  let mod_plan () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "plan";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod plan;"; target = "core/src/tools/handlers/plan.rs";
      enclosing = [];
      members = [] }
  let mod_plan_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "plan_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod plan_spec;"; target = "core/src/tools/handlers/plan_spec.rs";
      enclosing = [];
      members = [] }
  let mod_request_permissions () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "request_permissions";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod request_permissions;"; target = "core/src/tools/handlers/request_permissions.rs";
      enclosing = [];
      members = [] }
  let mod_request_plugin_install () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "request_plugin_install";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod request_plugin_install;"; target = "core/src/tools/handlers/request_plugin_install.rs";
      enclosing = [];
      members = [] }
  let mod_request_plugin_install_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "request_plugin_install_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod request_plugin_install_spec;"; target = "core/src/tools/handlers/request_plugin_install_spec.rs";
      enclosing = [];
      members = [] }
  let mod_request_user_input () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "request_user_input";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod request_user_input;"; target = "core/src/tools/handlers/request_user_input.rs";
      enclosing = [];
      members = [] }
  let mod_request_user_input_async () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "request_user_input_async";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod request_user_input_async;"; target = "core/src/tools/handlers/request_user_input_async.rs";
      enclosing = [];
      members = [] }
  let mod_request_user_input_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "request_user_input_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod request_user_input_spec;"; target = "core/src/tools/handlers/request_user_input_spec.rs";
      enclosing = [];
      members = [] }
  let mod_send_message_to_user_async () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "send_message_to_user_async";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod send_message_to_user_async;"; target = "core/src/tools/handlers/send_message_to_user_async.rs";
      enclosing = [];
      members = [] }
  let mod_shell_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "shell_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod shell_spec;"; target = "core/src/tools/handlers/shell_spec.rs";
      enclosing = [];
      members = [] }
  let mod_sleep () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "sleep";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod sleep;"; target = "core/src/tools/handlers/sleep.rs";
      enclosing = [];
      members = [] }
  let mod_test_sync () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "test_sync";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod test_sync;"; target = "core/src/tools/handlers/test_sync.rs";
      enclosing = [];
      members = [] }
  let mod_test_sync_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "test_sync_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod test_sync_spec;"; target = "core/src/tools/handlers/test_sync_spec.rs";
      enclosing = [];
      members = [] }
  let mod_tool_search () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "tool_search";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_search;"; target = "core/src/tools/handlers/tool_search.rs";
      enclosing = [];
      members = [] }
  let mod_tool_search_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "tool_search_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod tool_search_spec;"; target = "core/src/tools/handlers/tool_search_spec.rs";
      enclosing = [];
      members = [] }
  let mod_unified_exec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "unified_exec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod unified_exec;"; target = "core/src/tools/handlers/unified_exec.rs";
      enclosing = [];
      members = [] }
  let mod_view_image () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "view_image";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod view_image;"; target = "core/src/tools/handlers/view_image.rs";
      enclosing = [];
      members = [] }
  let mod_view_image_spec () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "view_image_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod view_image_spec;"; target = "core/src/tools/handlers/view_image_spec.rs";
      enclosing = [];
      members = [] }
  let mod_wait_for_environment () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "wait_for_environment";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod wait_for_environment;"; target = "core/src/tools/handlers/wait_for_environment.rs";
      enclosing = [];
      members = [] }
  let mod_permission_preapproval_tests () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "permission_preapproval_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"permission_preapproval_tests.rs\"]"];
      header = "mod permission_preapproval_tests;"; target = "core/src/tools/handlers/permission_preapproval_tests.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/mod.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::EffectiveAdditionalPermissions";
        "use super::implicit_granted_permissions";
        "use super::normalize_and_validate_additional_permissions";
        "use super::preapproved_permission_profile"; "use crate::sandboxing::SandboxPermissions";
        "use codex_protocol::models::AdditionalPermissionProfile";
        "use codex_protocol::models::FileSystemPermissions";
        "use codex_protocol::models::NetworkPermissions";
        "use codex_protocol::permissions::FileSystemAccessMode";
        "use codex_protocol::permissions::FileSystemPath";
        "use codex_protocol::permissions::FileSystemSandboxEntry";
        "use codex_protocol::permissions::FileSystemSandboxPolicyContext";
        "use codex_protocol::permissions::FileSystemSpecialPath";
        "use codex_protocol::protocol::AskForApproval";
        "use codex_protocol::protocol::GranularApprovalConfig";
        "use codex_sandboxing::policy_transforms::intersect_permission_profiles_with_context";
        "use codex_sandboxing::policy_transforms::merge_permission_profiles";
        "use codex_utils_absolute_path::AbsolutePathBuf"; "use codex_utils_path_uri::PathUri";
        "use pretty_assertions::assert_eq"; "use tempfile::tempdir"; "fn network_permissions";
        "fn file_system_permissions"; "fn local_context";
        "fn preapproved_permissions_work_when_request_permissions_tool_is_enabled_without_exec_permission_approvals_feature";
        "fn fresh_additional_permissions_still_require_exec_permission_approvals_feature";
        "fn implicit_sticky_grants_bypass_inline_permission_validation";
        "fn explicit_inline_permissions_do_not_use_implicit_sticky_grant_path";
        "fn relative_deny_glob_grants_remain_preapproved_after_materialization";
        "fn symbolic_tmpdir_preapproval_requires_executor_metadata"] }
  let all = [
    mod_apply_patch ();
    mod_apply_patch_spec ();
    mod_config ();
    mod_current_time ();
    mod_dynamic ();
    mod_environment_info ();
    mod_extension_tools ();
    mod_get_additional_context ();
    mod_get_context_remaining ();
    mod_get_context_remaining_spec ();
    mod_list_agent_models ();
    mod_list_available_plugins_to_install ();
    mod_list_available_plugins_to_install_spec ();
    mod_mcp ();
    mod_mcp_resource ();
    mod_mcp_resource_spec ();
    mod_multi_agents ();
    mod_multi_agents_common ();
    mod_multi_agents_spec ();
    mod_multi_agents_v2 ();
    mod_new_context_window ();
    mod_new_context_window_spec ();
    mod_plan ();
    mod_plan_spec ();
    mod_request_permissions ();
    mod_request_plugin_install ();
    mod_request_plugin_install_spec ();
    mod_request_user_input ();
    mod_request_user_input_async ();
    mod_request_user_input_spec ();
    mod_send_message_to_user_async ();
    mod_shell_spec ();
    mod_sleep ();
    mod_test_sync ();
    mod_test_sync_spec ();
    mod_tool_search ();
    mod_tool_search_spec ();
    mod_unified_exec ();
    mod_view_image ();
    mod_view_image_spec ();
    mod_wait_for_environment ();
    mod_permission_preapproval_tests ();
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersMultiAgents = struct
  let mod_close_agent () : module_decl =
    { source = "core/src/tools/handlers/multi_agents.rs"; name = "close_agent";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod close_agent;"; target = "core/src/tools/handlers/multi_agents/close_agent.rs";
      enclosing = [];
      members = [] }
  let mod_resume_agent () : module_decl =
    { source = "core/src/tools/handlers/multi_agents.rs"; name = "resume_agent";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod resume_agent;"; target = "core/src/tools/handlers/multi_agents/resume_agent.rs";
      enclosing = [];
      members = [] }
  let mod_send_input () : module_decl =
    { source = "core/src/tools/handlers/multi_agents.rs"; name = "send_input";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod send_input;"; target = "core/src/tools/handlers/multi_agents/send_input.rs";
      enclosing = [];
      members = [] }
  let mod_spawn () : module_decl =
    { source = "core/src/tools/handlers/multi_agents.rs"; name = "spawn";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod spawn;"; target = "core/src/tools/handlers/multi_agents/spawn.rs";
      enclosing = [];
      members = [] }
  let mod_wait () : module_decl =
    { source = "core/src/tools/handlers/multi_agents.rs"; name = "wait";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod wait;"; target = "core/src/tools/handlers/multi_agents/wait.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/multi_agents.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"multi_agents_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/multi_agents_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_close_agent ();
    mod_resume_agent ();
    mod_send_input ();
    mod_spawn ();
    mod_wait ();
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsSpec = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"multi_agents_spec_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/multi_agents_spec_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersMultiAgentsV2 = struct
  let mod_analytics () : module_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; name = "analytics";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod analytics;"; target = "core/src/tools/handlers/multi_agents_v2/analytics.rs";
      enclosing = [];
      members = [] }
  let mod_followup_task () : module_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; name = "followup_task";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod followup_task;"; target = "core/src/tools/handlers/multi_agents_v2/followup_task.rs";
      enclosing = [];
      members = [] }
  let mod_interrupt_agent () : module_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; name = "interrupt_agent";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod interrupt_agent;"; target = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs";
      enclosing = [];
      members = [] }
  let mod_list_agents () : module_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; name = "list_agents";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod list_agents;"; target = "core/src/tools/handlers/multi_agents_v2/list_agents.rs";
      enclosing = [];
      members = [] }
  let mod_message_tool () : module_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; name = "message_tool";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod message_tool;"; target = "core/src/tools/handlers/multi_agents_v2/message_tool.rs";
      enclosing = [];
      members = [] }
  let mod_send_message () : module_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; name = "send_message";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod send_message;"; target = "core/src/tools/handlers/multi_agents_v2/send_message.rs";
      enclosing = [];
      members = [] }
  let mod_spawn () : module_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; name = "spawn";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod spawn;"; target = "core/src/tools/handlers/multi_agents_v2/spawn.rs";
      enclosing = [];
      members = [] }
  let mod_wait () : module_decl =
    { source = "core/src/tools/handlers/multi_agents_v2.rs"; name = "wait";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod wait;"; target = "core/src/tools/handlers/multi_agents_v2/wait.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_analytics ();
    mod_followup_task ();
    mod_interrupt_agent ();
    mod_list_agents ();
    mod_message_tool ();
    mod_send_message ();
    mod_spawn ();
    mod_wait ();
  ]
end

module CoreSrcToolsHandlersRequestPluginInstall = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/request_plugin_install.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"request_plugin_install_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/request_plugin_install_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersRequestPluginInstallSpec = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/request_plugin_install_spec.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use codex_tools::JsonSchema"; "use pretty_assertions::assert_eq";
        "use std::collections::BTreeMap";
        "fn create_request_plugin_install_tool_uses_expected_legacy_wire_shape";
        "fn recommendation_context_uses_simplified_plugin_wire_shape"] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersRequestUserInput = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/request_user_input.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"request_user_input_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/request_user_input_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersRequestUserInputSpec = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/request_user_input_spec.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"request_user_input_spec_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/request_user_input_spec_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersShellSpec = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/shell_spec.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"shell_spec_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/shell_spec_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersTestSyncSpec = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/test_sync_spec.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"test_sync_spec_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/test_sync_spec_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersToolSearch = struct
  let mod_index_tests () : module_decl =
    { source = "core/src/tools/handlers/tool_search.rs"; name = "index_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tool_search_index_tests.rs\"]"];
      header = "mod index_tests;"; target = "core/src/tools/handlers/tool_search_index_tests.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/tool_search.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use crate::tools::handlers::DynamicToolHandler";
        "use crate::tools::handlers::McpHandler"; "use codex_mcp::ToolInfo";
        "use codex_protocol::dynamic_tools::DynamicToolFunctionSpec";
        "use codex_protocol::dynamic_tools::DynamicToolNamespaceSpec";
        "use codex_tools::ResponsesApiNamespace"; "use codex_tools::ResponsesApiNamespaceTool";
        "use codex_tools::ResponsesApiTool"; "use pretty_assertions::assert_eq";
        "use rmcp::model::Tool"; "use std::sync::Arc";
        "fn cache_reuses_immutable_handlers_and_rebuilds_for_current_registry_changes";
        "fn rejected_top_match_does_not_consume_the_result_limit";
        "fn cache_rechecks_dynamic_tool_metadata_while_reusing_immutable_mcp_handlers";
        "fn mixed_search_results_coalesce_mcp_namespaces"; "fn tool_info"] }
  let all = [
    mod_index_tests ();
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersToolSearchSpec = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/tool_search_spec.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use codex_tools::JsonSchema"; "use pretty_assertions::assert_eq";
        "use std::collections::BTreeMap";
        "fn create_tool_search_tool_deduplicates_and_renders_enabled_sources";
        "fn create_tool_search_tool_omits_sources_when_world_state_advertises_them";
        "fn create_tool_search_tool_bounds_aggregate_source_descriptions"] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersUnifiedExec = struct
  let mod_exec_command () : module_decl =
    { source = "core/src/tools/handlers/unified_exec.rs"; name = "exec_command";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod exec_command;"; target = "core/src/tools/handlers/unified_exec/exec_command.rs";
      enclosing = [];
      members = [] }
  let mod_preparation () : module_decl =
    { source = "core/src/tools/handlers/unified_exec.rs"; name = "preparation";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod preparation;"; target = "core/src/tools/handlers/unified_exec/preparation.rs";
      enclosing = [];
      members = [] }
  let mod_write_stdin () : module_decl =
    { source = "core/src/tools/handlers/unified_exec.rs"; name = "write_stdin";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod write_stdin;"; target = "core/src/tools/handlers/unified_exec/write_stdin.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/unified_exec.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"unified_exec_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/handlers/unified_exec_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_exec_command ();
    mod_preparation ();
    mod_write_stdin ();
    mod_tests ();
  ]
end

module CoreSrcToolsHandlersViewImage = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/handlers/view_image.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use crate::config::PermissionProfileSnapshot";
        "use crate::session::step_context::StepContext";
        "use crate::session::tests::make_session_and_context";
        "use crate::session::turn_context::TurnEnvironment";
        "use crate::tools::context::ToolCallSource"; "use crate::tools::context::ToolInvocation";
        "use crate::turn_diff_tracker::TurnDiffTracker";
        "use codex_protocol::models::PermissionProfile";
        "use codex_protocol::permissions::FileSystemAccessMode";
        "use codex_protocol::permissions::FileSystemSandboxEntry";
        "use codex_protocol::permissions::FileSystemSandboxPolicy";
        "use codex_protocol::permissions::NetworkSandboxPolicy";
        "use codex_utils_absolute_path::AbsolutePathBuf"; "use codex_utils_path_uri::PathUri";
        "use core_test_support::TempDirExt"; "use image::ImageBuffer"; "use image::ImageFormat";
        "use image::Rgba"; "use pretty_assertions::assert_eq"; "use serde_json::json";
        "use std::io::Cursor"; "use std::sync::Arc"; "use tokio::sync::Mutex";
        "fn replace_default_environment_cwd"; "fn tiny_png"; "fn log_preview_omits_image_data";
        "fn code_mode_result_returns_image_url_object";
        "fn handle_passes_sandbox_context_for_local_filesystem_reads";
        "fn handle_rejects_unsupported_detail"; "fn handle_accepts_explicit_high_detail";
        "fn handle_rejects_invalid_image_before_returning_output_to_code_mode"] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsHostedSpec = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/hosted_spec.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"hosted_spec_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/hosted_spec_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsMetadataMetrics = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/metadata_metrics.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"metadata_metrics_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/metadata_metrics_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsMod = struct
  let mod_approvals () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "approvals";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod approvals;"; target = "core/src/tools/approvals.rs";
      enclosing = [];
      members = [] }
  let mod_call_trace () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "call_trace";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod call_trace;"; target = "core/src/tools/call_trace.rs";
      enclosing = [];
      members = [] }
  let mod_code_mode () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "code_mode";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod code_mode;"; target = "core/src/tools/code_mode/mod.rs";
      enclosing = [];
      members = [] }
  let mod_context () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "context";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod context;"; target = "core/src/tools/context.rs";
      enclosing = [];
      members = [] }
  let mod_control_tool_analytics () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "control_tool_analytics";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod control_tool_analytics;"; target = "core/src/tools/control_tool_analytics.rs";
      enclosing = [];
      members = [] }
  let mod_events () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "events";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod events;"; target = "core/src/tools/events.rs";
      enclosing = [];
      members = [] }
  let mod_executed_tool_calls () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "executed_tool_calls";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod executed_tool_calls;"; target = "core/src/tools/executed_tool_calls.rs";
      enclosing = [];
      members = [] }
  let mod_handlers () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "handlers";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod handlers;"; target = "core/src/tools/handlers/mod.rs";
      enclosing = [];
      members = [] }
  let mod_hook_names () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "hook_names";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod hook_names;"; target = "core/src/tools/hook_names.rs";
      enclosing = [];
      members = [] }
  let mod_hosted_spec () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "hosted_spec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod hosted_spec;"; target = "core/src/tools/hosted_spec.rs";
      enclosing = [];
      members = [] }
  let mod_lifecycle () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "lifecycle";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod lifecycle;"; target = "core/src/tools/lifecycle.rs";
      enclosing = [];
      members = [] }
  let mod_metadata_metrics () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "metadata_metrics";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod metadata_metrics;"; target = "core/src/tools/metadata_metrics.rs";
      enclosing = [];
      members = [] }
  let mod_multi_agent_tool () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "multi_agent_tool";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod multi_agent_tool;"; target = "core/src/tools/multi_agent_tool.rs";
      enclosing = [];
      members = [] }
  let mod_native_tool_review () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "native_tool_review";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod native_tool_review;"; target = "core/src/tools/native_tool_review.rs";
      enclosing = [];
      members = [] }
  let mod_network_approval () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "network_approval";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod network_approval;"; target = "core/src/tools/network_approval.rs";
      enclosing = [];
      members = [] }
  let mod_orchestrator () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "orchestrator";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod orchestrator;"; target = "core/src/tools/orchestrator.rs";
      enclosing = [];
      members = [] }
  let mod_parallel () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "parallel";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod parallel;"; target = "core/src/tools/parallel.rs";
      enclosing = [];
      members = [] }
  let mod_registry () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "registry";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod registry;"; target = "core/src/tools/registry.rs";
      enclosing = [];
      members = [] }
  let mod_router () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "router";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod router;"; target = "core/src/tools/router.rs";
      enclosing = [];
      members = [] }
  let mod_runtimes () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "runtimes";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod runtimes;"; target = "core/src/tools/runtimes/mod.rs";
      enclosing = [];
      members = [] }
  let mod_sandboxing () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "sandboxing";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod sandboxing;"; target = "core/src/tools/sandboxing.rs";
      enclosing = [];
      members = [] }
  let mod_spec_plan () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "spec_plan";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod spec_plan;"; target = "core/src/tools/spec_plan.rs";
      enclosing = [];
      members = [] }
  let mod_tool_dispatch_trace () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "tool_dispatch_trace";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod tool_dispatch_trace;"; target = "core/src/tools/tool_dispatch_trace.rs";
      enclosing = [];
      members = [] }
  let mod_tool_namespaces_info () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "tool_namespaces_info";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_namespaces_info;"; target = "core/src/tools/tool_namespaces_info.rs";
      enclosing = [];
      members = [] }
  let mod_user_messaging () : module_decl =
    { source = "core/src/tools/mod.rs"; name = "user_messaging";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod user_messaging;"; target = "core/src/tools/user_messaging.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_approvals ();
    mod_call_trace ();
    mod_code_mode ();
    mod_context ();
    mod_control_tool_analytics ();
    mod_events ();
    mod_executed_tool_calls ();
    mod_handlers ();
    mod_hook_names ();
    mod_hosted_spec ();
    mod_lifecycle ();
    mod_metadata_metrics ();
    mod_multi_agent_tool ();
    mod_native_tool_review ();
    mod_network_approval ();
    mod_orchestrator ();
    mod_parallel ();
    mod_registry ();
    mod_router ();
    mod_runtimes ();
    mod_sandboxing ();
    mod_spec_plan ();
    mod_tool_dispatch_trace ();
    mod_tool_namespaces_info ();
    mod_user_messaging ();
  ]
end

module CoreSrcToolsNetworkApproval = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/network_approval.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"network_approval_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/network_approval_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsParallel = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/parallel.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use std::collections::BTreeMap";
        "use std::sync::atomic::AtomicUsize"; "use std::sync::atomic::Ordering";
        "use std::time::Duration"; "use crate::session::step_context::StepContext";
        "use crate::tools::context::FunctionToolOutput";
        "use crate::tools::context::ToolInvocation"; "use crate::tools::registry::CoreToolRuntime";
        "use crate::tools::registry::ToolExecutor"; "use crate::tools::registry::ToolRegistry";
        "use crate::tools::router::ToolRouter"; "use crate::turn_diff_tracker::TurnDiffTracker";
        "use codex_protocol::models::FunctionCallOutputBody";
        "use codex_protocol::models::FunctionCallOutputPayload";
        "use codex_protocol::openai_models::ToolMode"; "use codex_tools::ToolName";
        "use pretty_assertions::assert_eq"; "use tokio::sync::Notify";
        "use tracing_test::internal::MockWriter";
        "fn tool_path_invalidation_respects_trust_and_namespace";
        "fn tool_call_timing_guard_ignores_code_mode_source";
        "fn output_timing_works_without_logs_and_excludes_dispatch_waiting";
        "fn cancellation_before_dispatch_admission_logs_dispatch_only_timing";
        "struct ImmediateHandler"; "impl ToolExecutor<ToolInvocation> for ImmediateHandler";
        "struct PausedToolLifecycle";
        "impl codex_extension_api::ToolLifecycleContributor for PausedToolLifecycle";
        "fn completed_and_budget_stopped_tools_report_their_own_lifecycle"] }
  let mod_observation_tests () : module_decl =
    { source = "core/src/tools/parallel.rs"; name = "observation_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"parallel_observation_tests.rs\"]"];
      header = "mod observation_tests;"; target = "core/src/tools/parallel_observation_tests.rs";
      enclosing = [];
      members = [] }
  let mod_trace_tests () : module_decl =
    { source = "core/src/tools/parallel.rs"; name = "trace_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"parallel_trace_tests.rs\"]"];
      header = "mod trace_tests;"; target = "core/src/tools/parallel_trace_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
    mod_observation_tests ();
    mod_trace_tests ();
  ]
end

module CoreSrcToolsRegistry = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/registry.rs"; name = "tests";
      visibility = "pub(super)"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"registry_tests.rs\"]"];
      header = "pub(super) mod tests;"; target = "core/src/tools/registry_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsRouter = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/router.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"router_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/router_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsRuntimesApplyPatch = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/runtimes/apply_patch.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"apply_patch_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/runtimes/apply_patch_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsRuntimesMod = struct
  let mod_apply_patch () : module_decl =
    { source = "core/src/tools/runtimes/mod.rs"; name = "apply_patch";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod apply_patch;"; target = "core/src/tools/runtimes/apply_patch.rs";
      enclosing = [];
      members = [] }
  let mod_unified_exec () : module_decl =
    { source = "core/src/tools/runtimes/mod.rs"; name = "unified_exec";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod unified_exec;"; target = "core/src/tools/runtimes/unified_exec.rs";
      enclosing = [];
      members = [] }
  let mod_prepare_powershell_command_tests () : module_decl =
    { source = "core/src/tools/runtimes/mod.rs"; name = "prepare_powershell_command_tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod prepare_powershell_command_tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq";
        "fn inserts_no_profile_for_elevated_windows_sandbox";
        "fn inserts_no_profile_before_encoded_command"; "fn preserves_existing_no_profile";
        "fn leaves_legacy_restricted_token_backend_alone"; "fn leaves_unsandboxed_attempts_alone";
        "fn leaves_non_powershell_alone"; "fn local_sandboxed_powershell_uses_discovered_fallback";
        "fn remote_sandboxed_powershell_keeps_remote_store_path"] }
  let mod_tests () : module_decl =
    { source = "core/src/tools/runtimes/mod.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(all(test, unix))]"; "#[path = \"mod_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/runtimes/mod_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_apply_patch ();
    mod_unified_exec ();
    mod_prepare_powershell_command_tests ();
    mod_tests ();
  ]
end

module CoreSrcToolsRuntimesUnifiedExec = struct
  let mod_launch () : module_decl =
    { source = "core/src/tools/runtimes/unified_exec.rs"; name = "launch";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod launch;"; target = "core/src/tools/runtimes/unified_exec/launch.rs";
      enclosing = [];
      members = [] }
  let mod_snapshot_metrics () : module_decl =
    { source = "core/src/tools/runtimes/unified_exec.rs"; name = "snapshot_metrics";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod snapshot_metrics;"; target = "core/src/tools/runtimes/unified_exec/snapshot_metrics.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "core/src/tools/runtimes/unified_exec.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use crate::config::PermissionProfileSnapshot";
        "use crate::environment_selection::EnvironmentConfigOrigin";
        "use crate::exec::DEFAULT_EXEC_COMMAND_TIMEOUT_MS"; "use crate::shell::Shell";
        "use crate::shell::ShellInvocation";
        "use crate::tools::handlers::EffectiveAdditionalPermissions";
        "use crate::tools::handlers::unified_exec::ResolvedCommand";
        "use crate::tools::sandboxing::ToolRuntime"; "use codex_exec_server::Environment";
        "use codex_exec_server::LOCAL_ENVIRONMENT_ID";
        "use codex_protocol::config_types::WindowsSandboxLevel";
        "use codex_protocol::models::PermissionProfile";
        "use codex_protocol::protocol::EnvironmentConfig";
        "use codex_protocol::protocol::EnvironmentConfigState";
        "use codex_protocol::protocol::TurnEnvironmentSelection";
        "use codex_utils_absolute_path::AbsolutePathBuf"; "use codex_utils_path_uri::PathUri";
        "use pretty_assertions::assert_eq"; "use std::sync::Arc"; "use std::time::Duration";
        "use tempfile::tempdir"; "fn test_turn_environment";
        "fn unified_exec_options_combines_default_timeout_with_network_denial_cancellation";
        "fn approval_key_includes_environment_id"; "fn unified_exec_uses_the_trusted_sandbox_cwd";
        "fn test_prepared_command"; "fn test_request"] }
  let all = [
    mod_launch ();
    mod_snapshot_metrics ();
    mod_tests ();
  ]
end

module CoreSrcToolsSandboxing = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/sandboxing.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"sandboxing_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/sandboxing_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsSpecPlan = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/spec_plan.rs"; name = "tests";
      visibility = "pub(super)"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"spec_plan_tests.rs\"]"];
      header = "pub(super) mod tests;"; target = "core/src/tools/spec_plan_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsSpecPlanTests = struct
  let mod_strict_third_party () : module_decl =
    { source = "core/src/tools/spec_plan_tests.rs"; name = "strict_third_party";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"spec_plan_strict_third_party_tests.rs\"]"];
      header = "mod strict_third_party;"; target = "core/src/tools/spec_plan_strict_third_party_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_strict_third_party ();
  ]
end

module CoreSrcToolsToolDispatchTrace = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/tool_dispatch_trace.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tool_dispatch_trace_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/tool_dispatch_trace_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcToolsUserMessaging = struct
  let mod_tests () : module_decl =
    { source = "core/src/tools/user_messaging.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"user_messaging_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/tools/user_messaging_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcUnifiedExecAsyncWatcher = struct
  let mod_tests () : module_decl =
    { source = "core/src/unified_exec/async_watcher.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"async_watcher_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/unified_exec/async_watcher_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcUnifiedExecMod = struct
  let mod_async_watcher () : module_decl =
    { source = "core/src/unified_exec/mod.rs"; name = "async_watcher";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod async_watcher;"; target = "core/src/unified_exec/async_watcher.rs";
      enclosing = [];
      members = [] }
  let mod_command_sessions () : module_decl =
    { source = "core/src/unified_exec/mod.rs"; name = "command_sessions";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod command_sessions;"; target = "core/src/unified_exec/command_sessions.rs";
      enclosing = [];
      members = [] }
  let mod_errors () : module_decl =
    { source = "core/src/unified_exec/mod.rs"; name = "errors";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod errors;"; target = "core/src/unified_exec/errors.rs";
      enclosing = [];
      members = [] }
  let mod_oneshot () : module_decl =
    { source = "core/src/unified_exec/mod.rs"; name = "oneshot";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod oneshot;"; target = "core/src/unified_exec/oneshot.rs";
      enclosing = [];
      members = [] }
  let mod_output () : module_decl =
    { source = "core/src/unified_exec/mod.rs"; name = "output";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod output;"; target = "core/src/unified_exec/output.rs";
      enclosing = [];
      members = [] }
  let mod_process () : module_decl =
    { source = "core/src/unified_exec/mod.rs"; name = "process";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod process;"; target = "core/src/unified_exec/process.rs";
      enclosing = [];
      members = [] }
  let mod_process_manager () : module_decl =
    { source = "core/src/unified_exec/mod.rs"; name = "process_manager";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod process_manager;"; target = "core/src/unified_exec/process_manager.rs";
      enclosing = [];
      members = [] }
  let mod_process_state () : module_decl =
    { source = "core/src/unified_exec/mod.rs"; name = "process_state";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod process_state;"; target = "core/src/unified_exec/process_state.rs";
      enclosing = [];
      members = [] }
  let mod_shell_snapshot () : module_decl =
    { source = "core/src/unified_exec/mod.rs"; name = "shell_snapshot";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod shell_snapshot;"; target = "core/src/unified_exec/shell_snapshot.rs";
      enclosing = [];
      members = [] }
  let mod_stdin_approval () : module_decl =
    { source = "core/src/unified_exec/mod.rs"; name = "stdin_approval";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod stdin_approval;"; target = "core/src/unified_exec/stdin_approval.rs";
      enclosing = [];
      members = [] }
  let mod_process_tests () : module_decl =
    { source = "core/src/unified_exec/mod.rs"; name = "process_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"process_tests.rs\"]"];
      header = "mod process_tests;"; target = "core/src/unified_exec/process_tests.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "core/src/unified_exec/mod.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[cfg(unix)]"; "#[path = \"mod_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/unified_exec/mod_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_async_watcher ();
    mod_command_sessions ();
    mod_errors ();
    mod_oneshot ();
    mod_output ();
    mod_process ();
    mod_process_manager ();
    mod_process_state ();
    mod_shell_snapshot ();
    mod_stdin_approval ();
    mod_process_tests ();
    mod_tests ();
  ]
end

module CoreSrcUnifiedExecOneshot = struct
  let mod_tests () : module_decl =
    { source = "core/src/unified_exec/oneshot.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"oneshot_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/unified_exec/oneshot_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcUnifiedExecProcessManager = struct
  let mod_tests () : module_decl =
    { source = "core/src/unified_exec/process_manager.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"process_manager_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/unified_exec/process_manager_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CoreSrcUnifiedExecStdinApproval = struct
  let mod_tests () : module_decl =
    { source = "core/src/unified_exec/stdin_approval.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"stdin_approval_tests.rs\"]"];
      header = "mod tests;"; target = "core/src/unified_exec/stdin_approval_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

let all_decls =
  List.concat [
    CoreSrcToolsApprovals.all;
    CoreSrcToolsCodeModeDelegate.all;
    CoreSrcToolsCodeModeExecuteHandler.all;
    CoreSrcToolsCodeModeExecuteSpec.all;
    CoreSrcToolsCodeModeMod.all;
    CoreSrcToolsCodeModeOutput.all;
    CoreSrcToolsCodeModeWaitSpec.all;
    CoreSrcToolsContext.all;
    CoreSrcToolsEvents.all;
    CoreSrcToolsExecutedToolCallsRequestMetadata.all;
    CoreSrcToolsExecutedToolCallsSeenIds.all;
    CoreSrcToolsExecutedToolCalls.all;
    CoreSrcToolsHandlersApplyPatch.all;
    CoreSrcToolsHandlersApplyPatchSpec.all;
    CoreSrcToolsHandlersDynamic.all;
    CoreSrcToolsHandlersExtensionTools.all;
    CoreSrcToolsHandlersListAvailablePluginsToInstall.all;
    CoreSrcToolsHandlersListAvailablePluginsToInstallSpec.all;
    CoreSrcToolsHandlersMcp.all;
    CoreSrcToolsHandlersMcpResource.all;
    CoreSrcToolsHandlersMcpResourceSpec.all;
    CoreSrcToolsHandlersMod.all;
    CoreSrcToolsHandlersMultiAgents.all;
    CoreSrcToolsHandlersMultiAgentsSpec.all;
    CoreSrcToolsHandlersMultiAgentsV2.all;
    CoreSrcToolsHandlersRequestPluginInstall.all;
    CoreSrcToolsHandlersRequestPluginInstallSpec.all;
    CoreSrcToolsHandlersRequestUserInput.all;
    CoreSrcToolsHandlersRequestUserInputSpec.all;
    CoreSrcToolsHandlersShellSpec.all;
    CoreSrcToolsHandlersTestSyncSpec.all;
    CoreSrcToolsHandlersToolSearch.all;
    CoreSrcToolsHandlersToolSearchSpec.all;
    CoreSrcToolsHandlersUnifiedExec.all;
    CoreSrcToolsHandlersViewImage.all;
    CoreSrcToolsHostedSpec.all;
    CoreSrcToolsMetadataMetrics.all;
    CoreSrcToolsMod.all;
    CoreSrcToolsNetworkApproval.all;
    CoreSrcToolsParallel.all;
    CoreSrcToolsRegistry.all;
    CoreSrcToolsRouter.all;
    CoreSrcToolsRuntimesApplyPatch.all;
    CoreSrcToolsRuntimesMod.all;
    CoreSrcToolsRuntimesUnifiedExec.all;
    CoreSrcToolsSandboxing.all;
    CoreSrcToolsSpecPlan.all;
    CoreSrcToolsSpecPlanTests.all;
    CoreSrcToolsToolDispatchTrace.all;
    CoreSrcToolsUserMessaging.all;
    CoreSrcUnifiedExecAsyncWatcher.all;
    CoreSrcUnifiedExecMod.all;
    CoreSrcUnifiedExecOneshot.all;
    CoreSrcUnifiedExecProcessManager.all;
    CoreSrcUnifiedExecStdinApproval.all;
  ]
let total_members = total_members_of all_decls
