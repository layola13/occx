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
   module bodies the tools, apply-patch, file-system, file-search,
   file-watcher, exec-server-protocol, shell-command,
   execpolicy, git-utils and ext/goal share
   (152 occurrences) semantic 1:1: each declaration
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
let bodied_occurrences = 152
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


module ToolsSrcCatalogToolMessage = struct
  let mod_tests () : module_decl =
    { source = "tools/src/catalog_tool_message.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"catalog_tool_message_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/catalog_tool_message_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcCodeMode = struct
  let mod_tests () : module_decl =
    { source = "tools/src/code_mode.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"code_mode_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/code_mode_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcDynamicTool = struct
  let mod_tests () : module_decl =
    { source = "tools/src/dynamic_tool.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"dynamic_tool_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/dynamic_tool_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcImageDetail = struct
  let mod_tests () : module_decl =
    { source = "tools/src/image_detail.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"image_detail_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/image_detail_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcIndirectNamespacePrefixes = struct
  let mod_tests () : module_decl =
    { source = "tools/src/indirect_namespace_prefixes.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"indirect_namespace_prefixes_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/indirect_namespace_prefixes_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcJsonSchemaCompaction = struct
  let mod_tests () : module_decl =
    { source = "tools/src/json_schema/compaction.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"compaction_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/json_schema/compaction_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcJsonSchemaTypes = struct
  let mod_tests () : module_decl =
    { source = "tools/src/json_schema/types.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"types_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/json_schema/types_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcJsonSchema = struct
  let mod_compaction () : module_decl =
    { source = "tools/src/json_schema.rs"; name = "compaction";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod compaction;"; target = "tools/src/json_schema/compaction.rs";
      enclosing = [];
      members = [] }
  let mod_traversal () : module_decl =
    { source = "tools/src/json_schema.rs"; name = "traversal";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod traversal;"; target = "tools/src/json_schema/traversal.rs";
      enclosing = [];
      members = [] }
  let mod_types () : module_decl =
    { source = "tools/src/json_schema.rs"; name = "types";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod types;"; target = "tools/src/json_schema/types.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "tools/src/json_schema.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"json_schema_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/json_schema_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_compaction ();
    mod_traversal ();
    mod_types ();
    mod_tests ();
  ]
end

module ToolsSrcLib = struct
  let mod_catalog_tool_message () : module_decl =
    { source = "tools/src/lib.rs"; name = "catalog_tool_message";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod catalog_tool_message;"; target = "tools/src/catalog_tool_message.rs";
      enclosing = [];
      members = [] }
  let mod_code_mode () : module_decl =
    { source = "tools/src/lib.rs"; name = "code_mode";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod code_mode;"; target = "tools/src/code_mode.rs";
      enclosing = [];
      members = [] }
  let mod_dynamic_tool () : module_decl =
    { source = "tools/src/lib.rs"; name = "dynamic_tool";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod dynamic_tool;"; target = "tools/src/dynamic_tool.rs";
      enclosing = [];
      members = [] }
  let mod_function_call_error () : module_decl =
    { source = "tools/src/lib.rs"; name = "function_call_error";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod function_call_error;"; target = "tools/src/function_call_error.rs";
      enclosing = [];
      members = [] }
  let mod_functions_namespace_function_prefixes () : module_decl =
    { source = "tools/src/lib.rs"; name = "functions_namespace_function_prefixes";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod functions_namespace_function_prefixes;"; target = "tools/src/functions_namespace_function_prefixes.rs";
      enclosing = [];
      members = [] }
  let mod_goal_spec () : module_decl =
    { source = "tools/src/lib.rs"; name = "goal_spec";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod goal_spec;"; target = "tools/src/goal_spec.rs";
      enclosing = [];
      members = [] }
  let mod_image_detail () : module_decl =
    { source = "tools/src/lib.rs"; name = "image_detail";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod image_detail;"; target = "tools/src/image_detail.rs";
      enclosing = [];
      members = [] }
  let mod_indirect_namespace_prefixes () : module_decl =
    { source = "tools/src/lib.rs"; name = "indirect_namespace_prefixes";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod indirect_namespace_prefixes;"; target = "tools/src/indirect_namespace_prefixes.rs";
      enclosing = [];
      members = [] }
  let mod_json_schema () : module_decl =
    { source = "tools/src/lib.rs"; name = "json_schema";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod json_schema;"; target = "tools/src/json_schema.rs";
      enclosing = [];
      members = [] }
  let mod_mcp_tool () : module_decl =
    { source = "tools/src/lib.rs"; name = "mcp_tool";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod mcp_tool;"; target = "tools/src/mcp_tool.rs";
      enclosing = [];
      members = [] }
  let mod_output_schema () : module_decl =
    { source = "tools/src/lib.rs"; name = "output_schema";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod output_schema;"; target = "tools/src/output_schema.rs";
      enclosing = [];
      members = [] }
  let mod_request_plugin_install () : module_decl =
    { source = "tools/src/lib.rs"; name = "request_plugin_install";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod request_plugin_install;"; target = "tools/src/request_plugin_install.rs";
      enclosing = [];
      members = [] }
  let mod_response_history () : module_decl =
    { source = "tools/src/lib.rs"; name = "response_history";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod response_history;"; target = "tools/src/response_history.rs";
      enclosing = [];
      members = [] }
  let mod_responses_api () : module_decl =
    { source = "tools/src/lib.rs"; name = "responses_api";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod responses_api;"; target = "tools/src/responses_api.rs";
      enclosing = [];
      members = [] }
  let mod_tool_call () : module_decl =
    { source = "tools/src/lib.rs"; name = "tool_call";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_call;"; target = "tools/src/tool_call.rs";
      enclosing = [];
      members = [] }
  let mod_tool_config () : module_decl =
    { source = "tools/src/lib.rs"; name = "tool_config";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_config;"; target = "tools/src/tool_config.rs";
      enclosing = [];
      members = [] }
  let mod_tool_definition () : module_decl =
    { source = "tools/src/lib.rs"; name = "tool_definition";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_definition;"; target = "tools/src/tool_definition.rs";
      enclosing = [];
      members = [] }
  let mod_tool_discovery () : module_decl =
    { source = "tools/src/lib.rs"; name = "tool_discovery";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_discovery;"; target = "tools/src/tool_discovery.rs";
      enclosing = [];
      members = [] }
  let mod_tool_executor () : module_decl =
    { source = "tools/src/lib.rs"; name = "tool_executor";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_executor;"; target = "tools/src/tool_executor.rs";
      enclosing = [];
      members = [] }
  let mod_tool_output () : module_decl =
    { source = "tools/src/lib.rs"; name = "tool_output";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_output;"; target = "tools/src/tool_output.rs";
      enclosing = [];
      members = [] }
  let mod_tool_payload () : module_decl =
    { source = "tools/src/lib.rs"; name = "tool_payload";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_payload;"; target = "tools/src/tool_payload.rs";
      enclosing = [];
      members = [] }
  let mod_tool_search () : module_decl =
    { source = "tools/src/lib.rs"; name = "tool_search";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_search;"; target = "tools/src/tool_search.rs";
      enclosing = [];
      members = [] }
  let mod_tool_spec () : module_decl =
    { source = "tools/src/lib.rs"; name = "tool_spec";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_spec;"; target = "tools/src/tool_spec.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_catalog_tool_message ();
    mod_code_mode ();
    mod_dynamic_tool ();
    mod_function_call_error ();
    mod_functions_namespace_function_prefixes ();
    mod_goal_spec ();
    mod_image_detail ();
    mod_indirect_namespace_prefixes ();
    mod_json_schema ();
    mod_mcp_tool ();
    mod_output_schema ();
    mod_request_plugin_install ();
    mod_response_history ();
    mod_responses_api ();
    mod_tool_call ();
    mod_tool_config ();
    mod_tool_definition ();
    mod_tool_discovery ();
    mod_tool_executor ();
    mod_tool_output ();
    mod_tool_payload ();
    mod_tool_search ();
    mod_tool_spec ();
  ]
end

module ToolsSrcMcpTool = struct
  let mod_tests () : module_decl =
    { source = "tools/src/mcp_tool.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"mcp_tool_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/mcp_tool_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcOutputSchema = struct
  let mod_tests () : module_decl =
    { source = "tools/src/output_schema.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"output_schema_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/output_schema_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcRequestPluginInstall = struct
  let mod_tests () : module_decl =
    { source = "tools/src/request_plugin_install.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"request_plugin_install_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/request_plugin_install_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcResponseHistory = struct
  let mod_tests () : module_decl =
    { source = "tools/src/response_history.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use codex_protocol::models::ContentItem";
        "use codex_protocol::models::ResponseItem";
        "use codex_utils_output_truncation::TruncationPolicy";
        "use codex_utils_output_truncation::truncate_text"; "use pretty_assertions::assert_eq";
        "use super::retain_tail_from_last_n_user_messages";
        "use super::truncate_assistant_output_text_to_token_budget"; "fn message";
        "fn retains_tail_through_latest_user_message";
        "fn truncates_assistant_output_text_across_items"] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcResponsesApi = struct
  let mod_tests () : module_decl =
    { source = "tools/src/responses_api.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"responses_api_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/responses_api_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcToolConfig = struct
  let mod_tests () : module_decl =
    { source = "tools/src/tool_config.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tool_config_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/tool_config_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcToolDefinition = struct
  let mod_tests () : module_decl =
    { source = "tools/src/tool_definition.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tool_definition_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/tool_definition_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcToolDiscovery = struct
  let mod_tests () : module_decl =
    { source = "tools/src/tool_discovery.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tool_discovery_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/tool_discovery_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcToolOutput = struct
  let mod_tests () : module_decl =
    { source = "tools/src/tool_output.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tool_output_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/tool_output_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcToolSearch = struct
  let mod_tests () : module_decl =
    { source = "tools/src/tool_search.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tool_search_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/tool_search_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ToolsSrcToolSpec = struct
  let mod_tests () : module_decl =
    { source = "tools/src/tool_spec.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"tool_spec_tests.rs\"]"];
      header = "mod tests;"; target = "tools/src/tool_spec_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ApplyPatchSrcFileUpdate = struct
  let mod_tests () : module_decl =
    { source = "apply-patch/src/file_update.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"file_update_tests.rs\"]"];
      header = "mod tests;"; target = "apply-patch/src/file_update_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ApplyPatchSrcInvocation = struct
  let mod_tests () : module_decl =
    { source = "apply-patch/src/invocation.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use assert_matches::assert_matches";
        "use codex_exec_server::LOCAL_FS"; "use pretty_assertions::assert_eq"; "use std::fs";
        "use std::path::PathBuf"; "use std::string::ToString"; "use tempfile::tempdir";
        "fn wrap_patch"; "fn strs_to_strings"; "fn args_bash"; "fn args_powershell";
        "fn args_powershell_no_profile"; "fn args_pwsh"; "fn args_cmd"; "fn heredoc_script";
        "fn heredoc_script_ps"; "fn expected_single_add"; "fn assert_match_args";
        "fn assert_match_args_with_cwd"; "fn assert_match"; "fn assert_not_match";
        "fn test_implicit_patch_single_arg_is_error"; "fn test_implicit_patch_bash_script_is_error";
        "fn test_literal"; "fn test_literal_applypatch"; "fn test_heredoc";
        "fn test_heredoc_non_login_shell"; "fn test_heredoc_applypatch";
        "fn test_powershell_heredoc"; "fn test_powershell_heredoc_no_profile";
        "fn test_pwsh_heredoc";
        "fn test_apply_patch_interception_uses_cwd_convention_for_windows_pwsh_path";
        "fn test_cmd_heredoc_with_cd"; "fn test_heredoc_with_leading_cd";
        "fn test_cd_with_semicolon_is_ignored"; "fn test_cd_or_apply_patch_is_ignored";
        "fn test_cd_pipe_apply_patch_is_ignored"; "fn test_cd_single_quoted_path_with_spaces";
        "fn test_cd_path_must_be_literal"; "fn test_echo_and_apply_patch_is_ignored";
        "fn test_apply_patch_with_arg_is_ignored"; "fn test_double_cd_then_apply_patch_is_ignored";
        "fn test_cd_two_args_is_ignored"; "fn test_cd_then_apply_patch_then_extra_is_ignored";
        "fn test_echo_then_cd_and_apply_patch_is_ignored";
        "fn test_apply_patch_should_resolve_absolute_paths_in_cwd";
        "fn test_apply_patch_resolves_move_path_with_effective_cwd";
        "fn test_unreadable_destinations_still_verify"; "fn test_delete_symlink_still_verifies"] }
  let all = [
    mod_tests ();
  ]
end

module ApplyPatchSrcLib = struct
  let mod_file_update () : module_decl =
    { source = "apply-patch/src/lib.rs"; name = "file_update";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod file_update;"; target = "apply-patch/src/file_update.rs";
      enclosing = [];
      members = [] }
  let mod_invocation () : module_decl =
    { source = "apply-patch/src/lib.rs"; name = "invocation";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod invocation;"; target = "apply-patch/src/invocation.rs";
      enclosing = [];
      members = [] }
  let mod_parser () : module_decl =
    { source = "apply-patch/src/lib.rs"; name = "parser";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod parser;"; target = "apply-patch/src/parser.rs";
      enclosing = [];
      members = [] }
  let mod_seek_sequence () : module_decl =
    { source = "apply-patch/src/lib.rs"; name = "seek_sequence";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod seek_sequence;"; target = "apply-patch/src/seek_sequence.rs";
      enclosing = [];
      members = [] }
  let mod_standalone_executable () : module_decl =
    { source = "apply-patch/src/lib.rs"; name = "standalone_executable";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod standalone_executable;"; target = "apply-patch/src/standalone_executable.rs";
      enclosing = [];
      members = [] }
  let mod_streaming_parser () : module_decl =
    { source = "apply-patch/src/lib.rs"; name = "streaming_parser";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod streaming_parser;"; target = "apply-patch/src/streaming_parser.rs";
      enclosing = [];
      members = [] }
  let mod_text_file () : module_decl =
    { source = "apply-patch/src/lib.rs"; name = "text_file";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod text_file;"; target = "apply-patch/src/text_file.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "apply-patch/src/lib.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use codex_exec_server::LOCAL_FS";
        "use pretty_assertions::assert_eq"; "use std::fs"; "use tempfile::tempdir"; "fn wrap_patch";
        "fn test_add_file_hunk_creates_file_with_contents";
        "fn test_apply_patch_hunks_accept_relative_and_absolute_paths";
        "fn test_delete_file_hunk_removes_file"; "fn test_update_file_hunk_modifies_content";
        "fn test_update_file_hunk_can_move_file";
        "fn test_failed_move_returns_committed_destination_delta";
        "fn test_multiple_update_chunks_apply_to_single_file";
        "fn test_update_file_hunk_interleaved_changes";
        "fn test_pure_addition_chunk_followed_by_removal"; "fn test_update_line_with_unicode_dash";
        "fn test_apply_patch_fails_on_write_error";
        "fn test_unreadable_destinations_return_inexact_delta";
        "fn test_delete_symlink_returns_inexact_delta"] }
  let all = [
    mod_file_update ();
    mod_invocation ();
    mod_parser ();
    mod_seek_sequence ();
    mod_standalone_executable ();
    mod_streaming_parser ();
    mod_text_file ();
    mod_tests ();
  ]
end

module ApplyPatchSrcSeekSequence = struct
  let mod_tests () : module_decl =
    { source = "apply-patch/src/seek_sequence.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::seek_sequence"; "use std::string::ToString"; "fn to_vec";
        "fn test_exact_match_finds_sequence"; "fn test_rstrip_match_ignores_trailing_whitespace";
        "fn test_trim_match_ignores_leading_and_trailing_whitespace";
        "fn test_pattern_longer_than_input_returns_none"] }
  let all = [
    mod_tests ();
  ]
end

module ApplyPatchSrcStreamingParser = struct
  let mod_tests () : module_decl =
    { source = "apply-patch/src/streaming_parser.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use pretty_assertions::assert_eq"; "use std::path::PathBuf"; "use super::*";
        "fn test_streaming_patch_parser_streams_complete_lines_before_end_patch";
        "fn test_streaming_patch_parser_environment_id_mode";
        "fn test_streaming_patch_parser_large_patch_split_by_character";
        "fn test_streaming_patch_parser_keeps_indented_update_markers_as_context_lines";
        "fn test_streaming_patch_parser_preserves_bare_empty_update_lines";
        "fn test_streaming_patch_parser_ignores_empty_lines_after_end_of_file";
        "fn test_streaming_patch_parser_matches_line_ending_behavior";
        "fn test_streaming_patch_parser_finish_processes_final_line_without_newline";
        "fn test_streaming_patch_parser_finish_requires_end_patch";
        "fn test_streaming_patch_parser_rejects_content_after_end_patch";
        "fn test_streaming_patch_parser_returns_errors"] }
  let all = [
    mod_tests ();
  ]
end

module ApplyPatchTestsAll = struct
  let mod_suite () : module_decl =
    { source = "apply-patch/tests/all.rs"; name = "suite";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod suite;"; target = "apply-patch/tests/suite/mod.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_suite ();
  ]
end

module ApplyPatchTestsSuiteMod = struct
  let mod_cli () : module_decl =
    { source = "apply-patch/tests/suite/mod.rs"; name = "cli";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod cli;"; target = "apply-patch/tests/suite/cli.rs";
      enclosing = [];
      members = [] }
  let mod_no_follow () : module_decl =
    { source = "apply-patch/tests/suite/mod.rs"; name = "no_follow";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(unix)]"];
      header = "mod no_follow;"; target = "apply-patch/tests/suite/no_follow.rs";
      enclosing = [];
      members = [] }
  let mod_scenarios () : module_decl =
    { source = "apply-patch/tests/suite/mod.rs"; name = "scenarios";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod scenarios;"; target = "apply-patch/tests/suite/scenarios.rs";
      enclosing = [];
      members = [] }
  let mod_tool () : module_decl =
    { source = "apply-patch/tests/suite/mod.rs"; name = "tool";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(not(target_os = \"windows\"))]"];
      header = "mod tool;"; target = "apply-patch/tests/suite/tool.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_cli ();
    mod_no_follow ();
    mod_scenarios ();
    mod_tool ();
  ]
end

module FileSystemSrcLib = struct
  let mod_environment_accessor () : module_decl =
    { source = "file-system/src/lib.rs"; name = "environment_accessor";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod environment_accessor;"; target = "file-system/src/environment_accessor.rs";
      enclosing = [];
      members = [] }
  let mod_exec_permission_profile_serde () : module_decl =
    { source = "file-system/src/lib.rs"; name = "exec_permission_profile_serde";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod exec_permission_profile_serde;"; target = "file-system/src/exec_permission_profile_serde.rs";
      enclosing = [];
      members = [] }
  let mod_find_up () : module_decl =
    { source = "file-system/src/lib.rs"; name = "find_up";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod find_up;"; target = "file-system/src/find_up.rs";
      enclosing = [];
      members = [] }
  let mod_local_logs () : module_decl =
    { source = "file-system/src/lib.rs"; name = "local_logs";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod local_logs;"; target = "file-system/src/local_logs.rs";
      enclosing = [];
      members = [] }
  let mod_metadata_batch () : module_decl =
    { source = "file-system/src/lib.rs"; name = "metadata_batch";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod metadata_batch;"; target = "file-system/src/metadata_batch.rs";
      enclosing = [];
      members = [] }
  let mod_nfs () : module_decl =
    { source = "file-system/src/lib.rs"; name = "nfs";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod nfs;"; target = "file-system/src/nfs.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_environment_accessor ();
    mod_exec_permission_profile_serde ();
    mod_find_up ();
    mod_local_logs ();
    mod_metadata_batch ();
    mod_nfs ();
  ]
end

module FileSearchSrcLib = struct
  let mod_cli () : module_decl =
    { source = "file-search/src/lib.rs"; name = "cli";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod cli;"; target = "file-search/src/cli.rs";
      enclosing = [];
      members = [] }
  let mod_snapshot () : module_decl =
    { source = "file-search/src/lib.rs"; name = "snapshot";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod snapshot;"; target = "file-search/src/snapshot.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "file-search/src/lib.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"lib_tests.rs\"]"];
      header = "mod tests;"; target = "file-search/src/lib_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_cli ();
    mod_snapshot ();
    mod_tests ();
  ]
end

module FileSearchSrcLibTests = struct
  let mod_matcher_tests () : module_decl =
    { source = "file-search/src/lib_tests.rs"; name = "matcher_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"matcher_tests.rs\"]"];
      header = "mod matcher_tests;"; target = "file-search/src/matcher_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_matcher_tests ();
  ]
end

module FileWatcherSrcLib = struct
  let mod_tests () : module_decl =
    { source = "file-watcher/src/lib.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"file_watcher_tests.rs\"]"];
      header = "mod tests;"; target = "file-watcher/src/file_watcher_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ExecServerProtocolSrcCapabilities = struct
  let mod_tests () : module_decl =
    { source = "exec-server-protocol/src/capabilities.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"capabilities_tests.rs\"]"];
      header = "mod tests;"; target = "exec-server-protocol/src/capabilities_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ExecServerProtocolSrcLib = struct
  let mod_capabilities () : module_decl =
    { source = "exec-server-protocol/src/lib.rs"; name = "capabilities";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod capabilities;"; target = "exec-server-protocol/src/capabilities.rs";
      enclosing = [];
      members = [] }
  let mod_environment_config () : module_decl =
    { source = "exec-server-protocol/src/lib.rs"; name = "environment_config";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod environment_config;"; target = "exec-server-protocol/src/environment_config.rs";
      enclosing = [];
      members = [] }
  let mod_network_policy () : module_decl =
    { source = "exec-server-protocol/src/lib.rs"; name = "network_policy";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod network_policy;"; target = "exec-server-protocol/src/network_policy.rs";
      enclosing = [];
      members = [] }
  let mod_process_id () : module_decl =
    { source = "exec-server-protocol/src/lib.rs"; name = "process_id";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod process_id;"; target = "exec-server-protocol/src/process_id.rs";
      enclosing = [];
      members = [] }
  let mod_protocol () : module_decl =
    { source = "exec-server-protocol/src/lib.rs"; name = "protocol";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod protocol;"; target = "exec-server-protocol/src/protocol.rs";
      enclosing = [];
      members = [] }
  let mod_rpc () : module_decl =
    { source = "exec-server-protocol/src/lib.rs"; name = "rpc";
      visibility = "pub"; kind = File;
      attributes = [];
      header = "pub mod rpc;"; target = "exec-server-protocol/src/rpc.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_capabilities ();
    mod_environment_config ();
    mod_network_policy ();
    mod_process_id ();
    mod_protocol ();
    mod_rpc ();
  ]
end

module ExecServerProtocolSrcNetworkPolicy = struct
  let mod_tests () : module_decl =
    { source = "exec-server-protocol/src/network_policy.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"network_policy_tests.rs\"]"];
      header = "mod tests;"; target = "exec-server-protocol/src/network_policy_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ExecServerProtocolSrcProtocol = struct
  let mod_base64_bytes () : module_decl =
    { source = "exec-server-protocol/src/protocol.rs"; name = "base64_bytes";
      visibility = "private"; kind = Inline;
      attributes = [];
      header = "mod base64_bytes {"; target = "";
      enclosing = [];
      members = ["use super::BASE64_STANDARD"; "use base64::Engine as _"; "use serde::Deserialize";
        "use serde::Deserializer"; "use serde::Serializer"; "use std::sync::Arc"; "fn serialize";
        "fn deserialize"] }
  let mod_tests () : module_decl =
    { source = "exec-server-protocol/src/protocol.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::CapabilityRootDiscoverRequest"; "use super::WireExecParams";
        "fn discovery_v2_support_defaults_off_for_older_executors";
        "use super::EnvironmentCapabilities"; "use super::EnvironmentInfo";
        "use super::ExecExitedNotification"; "use super::ExecMetadata"; "use super::ExecParams";
        "use super::ExecResponse"; "use super::FsOpenMode"; "use super::FsOpenParams";
        "use super::FsReadFileParams"; "use super::HttpRequestParams";
        "use super::NetworkProxyCapabilities"; "use super::ProcessId";
        "use super::ProcessSandboxType"; "use super::ShellInfo"; "use super::WireFsOpenParams";
        "use super::WireFsReadFileParams"; "use codex_file_system::FileSystemSandboxContext";
        "use codex_file_system::WindowsSandboxSelection";
        "use codex_network_proxy::ManagedNetworkSandboxContext";
        "use codex_network_proxy::NetworkProxyAuditMetadata";
        "use codex_network_proxy::NetworkProxyConfig";
        "use codex_network_proxy::RemoteCredentialMasking";
        "use codex_network_proxy::RemoteNetworkProxyConfig";
        "use codex_network_proxy::RemoteNetworkProxyLaunchConfig";
        "use codex_protocol::config_types::WindowsSandboxProxySettingsMode";
        "use codex_protocol::models::ManagedFileSystemPermissions";
        "use codex_protocol::models::PermissionProfile";
        "use codex_protocol::permissions::FileSystemAccessMode";
        "use codex_protocol::permissions::FileSystemPath";
        "use codex_protocol::permissions::FileSystemSandboxEntry";
        "use codex_protocol::permissions::FileSystemSandboxPolicy";
        "use codex_protocol::permissions::FileSystemSpecialPath";
        "use codex_protocol::permissions::NetworkSandboxPolicy";
        "use codex_protocol::sandbox::SandboxOverride"; "use codex_utils_path_uri::PathUri";
        "use pretty_assertions::assert_eq"; "use std::collections::HashMap";
        "fn shared_byte_chunks_preserve_base64_and_owned_bytes";
        "fn exec_params_keeps_proxy_launch_separate_from_sandbox_facts";
        "fn exec_params_defaults_legacy_managed_network_unix_socket_policy";
        "fn environment_info_accepts_legacy_response_without_cwd";
        "fn environment_capabilities_accept_legacy_response_without_environment_config_read";
        "fn linux_approved_root_write_support_is_opt_in_on_the_wire";
        "fn environment_info_preserves_executor_metadata";
        "fn local_environment_info_reads_platform_temporary_directories";
        "fn local_environment_info_resolves_relative_temporary_directory";
        "fn filesystem_protocol_rejects_native_absolute_paths";
        "fn filesystem_protocol_round_trips_permission_entries";
        "fn filesystem_protocol_preserves_foreign_permission_path_json";
        "fn filesystem_protocol_prefers_explicit_policy_paths_over_legacy_fields";
        "fn filesystem_open_accepts_legacy_request_without_mode";
        "fn filesystem_open_and_capability_discovery_keep_their_existing_cwd_contracts";
        "fn filesystem_protocol_round_trips_legacy_policy_paths_as_uris";
        "fn http_request_timeout_treats_omitted_and_null_as_no_timeout";
        "fn exited_notification_accepts_legacy_payload_without_sandbox_denied";
        "fn exec_response_distinguishes_unknown_from_explicitly_unsandboxed"] }
  let all = [
    mod_base64_bytes ();
    mod_tests ();
  ]
end

module ExecServerProtocolSrcRpc = struct
  let mod_tests () : module_decl =
    { source = "exec-server-protocol/src/rpc.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"rpc_tests.rs\"]"];
      header = "mod tests;"; target = "exec-server-protocol/src/rpc_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ShellCommandSrcBash = struct
  let mod_tests () : module_decl =
    { source = "shell-command/src/bash.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq"; "fn parse_seq";
        "fn accepts_single_simple_command"; "fn accepts_multiple_commands_with_allowed_operators";
        "fn extracts_double_and_single_quoted_strings";
        "fn accepts_double_quoted_strings_with_newlines"; "fn accepts_mixed_quote_concatenation";
        "fn rejects_double_quoted_strings_with_expansions"; "fn accepts_numbers_as_words";
        "fn rejects_parentheses_and_subshells"; "fn rejects_redirections_and_unsupported_operators";
        "fn rejects_command_and_process_substitutions_and_expansions";
        "fn rejects_runtime_expansion_in_plain_words"; "fn preserves_quoted_literals";
        "fn rejects_double_quoted_escapes"; "fn rejects_variable_assignment_prefix";
        "fn rejects_trailing_operator_parse_error";
        "fn rejects_empty_command_position_with_leading_operator";
        "fn rejects_empty_command_position_with_double_separator";
        "fn rejects_empty_command_position_with_empty_pipeline_segment";
        "fn parse_zsh_lc_plain_commands"; "fn accepts_concatenated_flag_and_value";
        "fn accepts_concatenated_flag_with_single_quotes";
        "fn rejects_concatenation_with_variable_substitution";
        "fn rejects_concatenation_with_command_substitution"] }
  let all = [
    mod_tests ();
  ]
end

module ShellCommandSrcCommandSafetyIsDangerousCommand = struct
  let mod_windows_dangerous_commands () : module_decl =
    { source = "shell-command/src/command_safety/is_dangerous_command.rs"; name = "windows_dangerous_commands";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"windows_dangerous_commands.rs\"]"];
      header = "mod windows_dangerous_commands;"; target = "shell-command/src/command_safety/windows_dangerous_commands.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "shell-command/src/command_safety/is_dangerous_command.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq"; "fn vec_str";
        "fn rm_rf_is_dangerous"; "fn rm_f_is_dangerous"; "fn forced_rm_variants_are_dangerous";
        "fn deeply_nested_command_wrappers_fail_closed";
        "fn forced_rm_in_complex_shell_syntax_is_dangerous";
        "fn non_forced_or_non_literal_rm_is_not_dangerous";
        "fn direct_powershell_words_return_other_match_on_windows"] }
  let all = [
    mod_windows_dangerous_commands ();
    mod_tests ();
  ]
end

module ShellCommandSrcCommandSafetyMod = struct
  let mod_powershell_parser () : module_decl =
    { source = "shell-command/src/command_safety/mod.rs"; name = "powershell_parser";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[allow(dead_code)]"];
      header = "mod powershell_parser;"; target = "shell-command/src/command_safety/powershell_parser.rs";
      enclosing = [];
      members = [] }
  let mod_powershell_tree_sitter () : module_decl =
    { source = "shell-command/src/command_safety/mod.rs"; name = "powershell_tree_sitter";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod powershell_tree_sitter;"; target = "shell-command/src/command_safety/powershell_tree_sitter.rs";
      enclosing = [];
      members = [] }
  let mod_is_dangerous_command () : module_decl =
    { source = "shell-command/src/command_safety/mod.rs"; name = "is_dangerous_command";
      visibility = "pub"; kind = File;
      attributes = [];
      header = "pub mod is_dangerous_command;"; target = "shell-command/src/command_safety/is_dangerous_command.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_powershell_parser ();
    mod_powershell_tree_sitter ();
    mod_is_dangerous_command ();
  ]
end

module ShellCommandSrcCommandSafetyPowershellParser = struct
  let mod_tests () : module_decl =
    { source = "shell-command/src/command_safety/powershell_parser.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(all(test, windows))]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq"; "fn spawn_parser";
        "fn parser_process_handles_multiple_requests";
        "fn parser_process_rejects_stop_parsing_forms"; "fn parser_process_rejects_param_blocks";
        "fn parser_process_rejects_named_blocks"; "fn parser_process_rejects_using_statements";
        "fn parser_process_rejects_trap_blocks"] }
  let all = [
    mod_tests ();
  ]
end

module ShellCommandSrcCommandSafetyPowershellTreeSitter = struct
  let mod_tests () : module_decl =
    { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"powershell_tree_sitter_tests.rs\"]"];
      header = "mod tests;"; target = "shell-command/src/command_safety/powershell_tree_sitter_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ShellCommandSrcCommandSafetyWindowsDangerousCommands = struct
  let mod_tests () : module_decl =
    { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::is_dangerous_command_windows"; "fn vec_str";
        "fn powershell_start_process_url_is_dangerous";
        "fn powershell_start_process_url_with_trailing_semicolon_is_dangerous";
        "fn powershell_start_process_mixed_case_urls_are_dangerous";
        "fn powershell_start_process_local_is_not_flagged"; "fn cmd_start_with_url_is_dangerous";
        "fn msedge_with_url_is_dangerous"; "fn explorer_with_directory_is_not_flagged";
        "fn powershell_remove_item_force_is_dangerous";
        "fn powershell_remove_item_recurse_force_is_dangerous";
        "fn powershell_ri_alias_force_is_dangerous";
        "fn powershell_remove_item_without_force_is_not_flagged"; "fn cmd_del_force_is_dangerous";
        "fn cmd_erase_force_is_dangerous"; "fn cmd_del_without_force_is_not_flagged";
        "fn cmd_rd_recursive_is_dangerous"; "fn cmd_rd_without_quiet_is_not_flagged";
        "fn cmd_rmdir_recursive_is_dangerous";
        "fn powershell_remove_item_path_recurse_force_is_dangerous";
        "fn powershell_remove_item_force_with_semicolon_is_dangerous";
        "fn powershell_remove_item_force_inside_block_is_dangerous";
        "fn powershell_remove_item_force_inside_brackets_is_dangerous";
        "fn cmd_del_path_containing_f_is_not_flagged"; "fn cmd_rd_path_containing_s_is_not_flagged";
        "fn cmd_bypass_chained_del_is_dangerous"; "fn powershell_chained_no_space_is_dangerous";
        "fn powershell_comma_separated_is_dangerous"; "fn cmd_echo_del_is_not_dangerous";
        "fn cmd_del_single_string_argument_is_dangerous";
        "fn cmd_del_chained_single_string_argument_is_dangerous";
        "fn cmd_chained_no_space_del_is_dangerous";
        "fn cmd_chained_andand_no_space_del_is_dangerous";
        "fn cmd_chained_oror_no_space_del_is_dangerous";
        "fn cmd_start_url_single_string_is_dangerous"; "fn cmd_chained_no_space_rmdir_is_dangerous";
        "fn cmd_del_force_uppercase_flag_is_dangerous"; "fn cmdexe_r_del_force_is_dangerous";
        "fn cmd_start_quoted_url_single_string_is_dangerous";
        "fn cmd_start_title_then_url_is_dangerous"; "fn powershell_rm_alias_force_is_dangerous";
        "fn powershell_benign_force_separate_command_is_not_dangerous"] }
  let all = [
    mod_tests ();
  ]
end

module ShellCommandSrcLib = struct
  let mod_shell_detect () : module_decl =
    { source = "shell-command/src/lib.rs"; name = "shell_detect";
      visibility = "pub"; kind = File;
      attributes = [];
      header = "pub mod shell_detect;"; target = "shell-command/src/shell_detect.rs";
      enclosing = [];
      members = [] }
  let mod_shell_snapshot () : module_decl =
    { source = "shell-command/src/lib.rs"; name = "shell_snapshot";
      visibility = "pub"; kind = File;
      attributes = [];
      header = "pub mod shell_snapshot;"; target = "shell-command/src/shell_snapshot.rs";
      enclosing = [];
      members = [] }
  let mod_startup () : module_decl =
    { source = "shell-command/src/lib.rs"; name = "startup";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod startup;"; target = "shell-command/src/startup.rs";
      enclosing = [];
      members = [] }
  let mod_bash () : module_decl =
    { source = "shell-command/src/lib.rs"; name = "bash";
      visibility = "pub"; kind = File;
      attributes = [];
      header = "pub mod bash;"; target = "shell-command/src/bash.rs";
      enclosing = [];
      members = [] }
  let mod_command_safety () : module_decl =
    { source = "shell-command/src/lib.rs"; name = "command_safety";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod command_safety;"; target = "shell-command/src/command_safety/mod.rs";
      enclosing = [];
      members = [] }
  let mod_parse_command () : module_decl =
    { source = "shell-command/src/lib.rs"; name = "parse_command";
      visibility = "pub"; kind = File;
      attributes = [];
      header = "pub mod parse_command;"; target = "shell-command/src/parse_command.rs";
      enclosing = [];
      members = [] }
  let mod_powershell () : module_decl =
    { source = "shell-command/src/lib.rs"; name = "powershell";
      visibility = "pub"; kind = File;
      attributes = [];
      header = "pub mod powershell;"; target = "shell-command/src/powershell.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_shell_detect ();
    mod_shell_snapshot ();
    mod_startup ();
    mod_bash ();
    mod_command_safety ();
    mod_parse_command ();
    mod_powershell ();
  ]
end

module ShellCommandSrcParseCommand = struct
  let mod_tests () : module_decl =
    { source = "shell-command/src/parse_command.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"; "#[allow(clippy::items_after_test_module)]"; "/// Tests are at the top to encourage using TDD + Codex to fix the implementation."];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq"; "use std::path::PathBuf";
        "use std::string::ToString"; "fn shlex_split_safe"; "fn vec_str"; "fn assert_parsed";
        "fn git_status_is_unknown"; "fn supports_git_grep_and_ls_files"; "fn handles_git_pipe_wc";
        "fn bash_lc_redirect_not_quoted"; "fn handles_complex_bash_command_head";
        "fn supports_searching_for_navigate_to_route"; "fn handles_complex_bash_command";
        "fn supports_rg_files_with_path_and_pipe"; "fn supports_rg_files_then_head";
        "fn keeps_mutating_xargs_pipeline"; "fn collapses_plain_pipeline_when_any_stage_is_unknown";
        "fn collapses_pipeline_with_helper_when_later_stage_is_unknown";
        "fn rg_files_with_matches_flags_are_search"; "fn supports_cat"; "fn zsh_lc_supports_cat";
        "fn supports_bat"; "fn supports_batcat"; "fn supports_less"; "fn supports_more";
        "fn cd_then_cat_is_single_read"; "fn cd_with_double_dash_then_cat_is_read";
        "fn cd_with_multiple_operands_uses_last"; "fn bash_cd_then_bar_is_same_as_bar";
        "fn bash_cd_then_cat_is_read"; "fn supports_ls_with_pipe"; "fn supports_eza_exa_tree_du";
        "fn supports_head_n"; "fn supports_head_file_only"; "fn supports_cat_sed_n";
        "fn supports_tail_n_plus"; "fn supports_tail_n_last_lines"; "fn supports_tail_file_only";
        "fn supports_npm_run_build_is_unknown"; "fn supports_grep_recursive_current_dir";
        "fn supports_grep_recursive_specific_file"; "fn supports_egrep_and_fgrep";
        "fn grep_files_with_matches_flags_are_search";
        "fn supports_grep_query_with_slashes_not_shortened";
        "fn supports_grep_weird_backtick_in_query"; "fn supports_cd_and_rg_files";
        "fn supports_single_string_script_with_cd_and_pipe"; "fn supports_python_walks_files";
        "fn supports_python3_walks_files"; "fn python_without_file_walk_is_unknown";
        "fn small_formatting_always_true_commands"; "fn awk_behavior"; "fn head_behavior";
        "fn tail_behavior"; "fn sed_behavior"; "fn keeps_mutating_sed_in_compound_command";
        "fn ignores_sed_operands_after_double_dash_when_checking_mutation";
        "fn empty_tokens_is_not_small"; "fn supports_nl_then_sed_reading"; "fn supports_sed_n";
        "fn supports_awk_with_file"; "fn filters_out_printf"; "fn drops_yes_in_pipelines";
        "fn supports_sed_n_then_nl_as_search"; "fn preserves_rg_with_spaces"; "fn ls_with_glob";
        "fn strips_true_in_sequence"; "fn strips_true_inside_bash_lc"; "fn shorten_path_on_windows";
        "fn head_with_no_space"; "fn bash_dash_c_pipeline_parsing"; "fn tail_with_no_space";
        "fn grep_with_query_and_path"; "fn supports_ag_ack_pt_rga";
        "fn ag_ack_pt_files_with_matches_flags_are_search"; "fn rg_with_equals_style_flags";
        "fn cat_with_double_dash_and_sed_ranges"; "fn drop_trailing_nl_in_pipeline";
        "fn ls_with_time_style_and_path"; "fn fd_file_finder_variants"; "fn find_basic_name_filter";
        "fn find_type_only_path"; "fn bin_bash_lc_sed"; "fn bin_zsh_lc_sed";
        "fn powershell_command_is_stripped"; "fn powershell_file_reads_are_classified";
        "fn complex_powershell_file_reads_are_intentionally_not_classified";
        "fn pwsh_with_noprofile_and_c_alias_is_stripped"; "fn powershell_with_path_is_stripped"] }
  let all = [
    mod_tests ();
  ]
end

module ShellCommandSrcPowershell = struct
  let mod_tests () : module_decl =
    { source = "shell-command/src/powershell.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::UTF8_OUTPUT_PREFIX"; "use super::extract_powershell_command";
        "use super::parse_powershell_command_into_plain_commands";
        "use super::parse_powershell_script_into_plain_commands";
        "use super::prefix_powershell_script_with_utf8"; "fn extracts_basic_powershell_command";
        "fn extracts_lowercase_flags"; "fn extracts_full_path_powershell_command";
        "fn extracts_with_noprofile_and_alias";
        "fn parses_powershell_command_chains_and_preserves_windows_paths";
        "fn prefixes_powershell_command_with_best_effort_utf8"; "fn does_not_duplicate_utf8_prefix";
        "fn parses_plain_powershell_commands"; "fn parses_multiple_plain_powershell_commands"] }
  let all = [
    mod_tests ();
  ]
end

module ShellCommandSrcShellDetect = struct
  let mod_tests () : module_decl =
    { source = "shell-command/src/shell_detect.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq";
        "fn windows_shell_tracks_powershell_installation_and_removal";
        "fn elevated_sandbox_filter_rejects_store_and_script_powershell_paths";
        "fn elevated_sandbox_filter_preserves_ordered_fallback"; "fn test_detect_shell_type"] }
  let all = [
    mod_tests ();
  ]
end

module ShellCommandSrcShellSnapshot = struct
  let mod_capture () : module_decl =
    { source = "shell-command/src/shell_snapshot.rs"; name = "capture";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"shell_snapshot_capture.rs\"]"];
      header = "mod capture;"; target = "shell-command/src/shell_snapshot_capture.rs";
      enclosing = [];
      members = [] }
  let mod_credentials () : module_decl =
    { source = "shell-command/src/shell_snapshot.rs"; name = "credentials";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"shell_snapshot_credentials.rs\"]"];
      header = "mod credentials;"; target = "shell-command/src/shell_snapshot_credentials.rs";
      enclosing = [];
      members = [] }
  let mod_exports () : module_decl =
    { source = "shell-command/src/shell_snapshot.rs"; name = "exports";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"shell_snapshot_exports.rs\"]"];
      header = "mod exports;"; target = "shell-command/src/shell_snapshot_exports.rs";
      enclosing = [];
      members = [] }
  let mod_literals () : module_decl =
    { source = "shell-command/src/shell_snapshot.rs"; name = "literals";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"shell_snapshot_literals.rs\"]"];
      header = "mod literals;"; target = "shell-command/src/shell_snapshot_literals.rs";
      enclosing = [];
      members = [] }
  let mod_render () : module_decl =
    { source = "shell-command/src/shell_snapshot.rs"; name = "render";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"shell_snapshot_render.rs\"]"];
      header = "mod render;"; target = "shell-command/src/shell_snapshot_render.rs";
      enclosing = [];
      members = [] }
  let mod_restore () : module_decl =
    { source = "shell-command/src/shell_snapshot.rs"; name = "restore";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"shell_snapshot_restore.rs\"]"];
      header = "mod restore;"; target = "shell-command/src/shell_snapshot_restore.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "shell-command/src/shell_snapshot.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(all(test, unix))]"; "#[path = \"shell_snapshot_tests.rs\"]"];
      header = "mod tests;"; target = "shell-command/src/shell_snapshot_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_capture ();
    mod_credentials ();
    mod_exports ();
    mod_literals ();
    mod_render ();
    mod_restore ();
    mod_tests ();
  ]
end

module ExecpolicySrcAmend = struct
  let mod_tests () : module_decl =
    { source = "execpolicy/src/amend.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq"; "use tempfile::tempdir";
        "fn appends_rule_and_creates_directories"; "fn appends_rule_without_duplicate_newline";
        "fn inserts_newline_when_missing_before_append"; "fn appends_network_rule";
        "fn appends_prefix_and_network_rules"; "fn rejects_wildcard_network_rule_host"] }
  let all = [
    mod_tests ();
  ]
end

module ExecpolicySrcLib = struct
  let mod_amend () : module_decl =
    { source = "execpolicy/src/lib.rs"; name = "amend";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod amend;"; target = "execpolicy/src/amend.rs";
      enclosing = [];
      members = [] }
  let mod_error () : module_decl =
    { source = "execpolicy/src/lib.rs"; name = "error";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod error;"; target = "execpolicy/src/error.rs";
      enclosing = [];
      members = [] }
  let mod_execpolicycheck () : module_decl =
    { source = "execpolicy/src/lib.rs"; name = "execpolicycheck";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod execpolicycheck;"; target = "execpolicy/src/execpolicycheck.rs";
      enclosing = [];
      members = [] }
  let mod_parser () : module_decl =
    { source = "execpolicy/src/lib.rs"; name = "parser";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod parser;"; target = "execpolicy/src/parser.rs";
      enclosing = [];
      members = [] }
  let mod_sandbox_migration () : module_decl =
    { source = "execpolicy/src/lib.rs"; name = "sandbox_migration";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod sandbox_migration;"; target = "execpolicy/src/sandbox_migration.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_amend ();
    mod_error ();
    mod_execpolicycheck ();
    mod_parser ();
    mod_sandbox_migration ();
  ]
end

module ExecpolicySrcSandboxMigration = struct
  let mod_tests () : module_decl =
    { source = "execpolicy/src/sandbox_migration.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"sandbox_migration_tests.rs\"]"];
      header = "mod tests;"; target = "execpolicy/src/sandbox_migration_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module GitUtilsSrcApply = struct
  let mod_tests () : module_decl =
    { source = "git-utils/src/apply.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use std::path::Path"; "use std::sync::Mutex";
        "use std::sync::OnceLock"; "fn env_lock"; "fn run"; "fn init_repo";
        "fn read_file_normalized"; "fn extract_paths_handles_quoted_headers";
        "fn extract_paths_ignores_dev_null_header";
        "fn extract_paths_unescapes_c_style_in_quoted_headers";
        "fn parse_output_unescapes_quoted_paths"; "fn apply_add_success";
        "fn apply_modify_conflict"; "fn apply_modify_skipped_missing_index";
        "fn apply_then_revert_success"; "fn revert_preflight_does_not_stage_index";
        "fn preflight_blocks_partial_changes"] }
  let all = [
    mod_tests ();
  ]
end

module GitUtilsSrcBaseline = struct
  let mod_recovery_tests () : module_decl =
    { source = "git-utils/src/baseline.rs"; name = "recovery_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"baseline_recovery_tests.rs\"]"];
      header = "mod recovery_tests;"; target = "git-utils/src/baseline_recovery_tests.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "git-utils/src/baseline.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq"; "use std::fs";
        "use std::process::Command"; "use tempfile::TempDir"; "fn git_stdout";
        "fn reset_creates_fresh_baseline"; "fn ensure_recovers_from_unborn_repository";
        "fn write_index_ignores_configured_hooks_path";
        "fn diff_reports_added_modified_and_deleted_files"; "fn reset_drops_previous_history";
        "fn status_scan_does_not_write_added_file_blobs";
        "fn reports_executable_bit_changes_as_modified"] }
  let all = [
    mod_recovery_tests ();
    mod_tests ();
  ]
end

module GitUtilsSrcBranch = struct
  let mod_tests () : module_decl =
    { source = "git-utils/src/branch.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::merge_base_with_head"; "use crate::GitToolingError";
        "use pretty_assertions::assert_eq"; "use std::path::Path"; "use std::process::Command";
        "use tempfile::tempdir"; "fn run_git_in"; "fn run_git_stdout"; "fn init_test_repo";
        "fn commit"; "fn merge_base_returns_shared_commit";
        "fn merge_base_prefers_upstream_when_remote_ahead";
        "fn merge_base_returns_none_when_branch_missing"] }
  let all = [
    mod_tests ();
  ]
end

module GitUtilsSrcFsmonitor = struct
  let mod_tests () : module_decl =
    { source = "git-utils/src/fsmonitor.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"fsmonitor_tests.rs\"]"];
      header = "mod tests;"; target = "git-utils/src/fsmonitor_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module GitUtilsSrcGitProcess = struct
  let mod_tests () : module_decl =
    { source = "git-utils/src/git_process.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"git_process_tests.rs\"]"];
      header = "mod tests;"; target = "git-utils/src/git_process_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module GitUtilsSrcInfoRemotes = struct
  let mod_tests () : module_decl =
    { source = "git-utils/src/info/remotes.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"remotes_tests.rs\"]"];
      header = "mod tests;"; target = "git-utils/src/info/remotes_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module GitUtilsSrcInfo = struct
  let mod_remotes () : module_decl =
    { source = "git-utils/src/info.rs"; name = "remotes";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod remotes;"; target = "git-utils/src/info/remotes.rs";
      enclosing = [];
      members = [] }
  let mod_diff_tests () : module_decl =
    { source = "git-utils/src/info.rs"; name = "diff_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"diff_tests.rs\"]"];
      header = "mod diff_tests;"; target = "git-utils/src/diff_tests.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "git-utils/src/info.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq";
        "use std::collections::BTreeMap"; "use std::process::Stdio";
        "fn git_metadata_commands_do_not_inherit_stdin";
        "fn canonicalize_git_remote_url_normalizes_github_variants";
        "fn canonicalize_git_remote_url_handles_ghe_without_lowercasing_path";
        "fn canonicalize_git_remote_url_rejects_non_repository_values";
        "fn git_metadata_collection_sanitizes_rewritten_remote_credentials";
        "fn local_git_branches_excludes_detached_head_entry";
        "fn fsmonitor_override_rejects_configured_helper";
        "fn fsmonitor_override_uses_effective_layered_config_value"] }
  let all = [
    mod_remotes ();
    mod_diff_tests ();
    mod_tests ();
  ]
end

module GitUtilsSrcLib = struct
  let mod_apply () : module_decl =
    { source = "git-utils/src/lib.rs"; name = "apply";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod apply;"; target = "git-utils/src/apply.rs";
      enclosing = [];
      members = [] }
  let mod_baseline () : module_decl =
    { source = "git-utils/src/lib.rs"; name = "baseline";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod baseline;"; target = "git-utils/src/baseline.rs";
      enclosing = [];
      members = [] }
  let mod_branch () : module_decl =
    { source = "git-utils/src/lib.rs"; name = "branch";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod branch;"; target = "git-utils/src/branch.rs";
      enclosing = [];
      members = [] }
  let mod_errors () : module_decl =
    { source = "git-utils/src/lib.rs"; name = "errors";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod errors;"; target = "git-utils/src/errors.rs";
      enclosing = [];
      members = [] }
  let mod_fsmonitor () : module_decl =
    { source = "git-utils/src/lib.rs"; name = "fsmonitor";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod fsmonitor;"; target = "git-utils/src/fsmonitor.rs";
      enclosing = [];
      members = [] }
  let mod_git_process () : module_decl =
    { source = "git-utils/src/lib.rs"; name = "git_process";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod git_process;"; target = "git-utils/src/git_process.rs";
      enclosing = [];
      members = [] }
  let mod_info () : module_decl =
    { source = "git-utils/src/lib.rs"; name = "info";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod info;"; target = "git-utils/src/info.rs";
      enclosing = [];
      members = [] }
  let mod_operations () : module_decl =
    { source = "git-utils/src/lib.rs"; name = "operations";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod operations;"; target = "git-utils/src/operations.rs";
      enclosing = [];
      members = [] }
  let mod_platform () : module_decl =
    { source = "git-utils/src/lib.rs"; name = "platform";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod platform;"; target = "git-utils/src/platform.rs";
      enclosing = [];
      members = [] }
  let mod_status () : module_decl =
    { source = "git-utils/src/lib.rs"; name = "status";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod status;"; target = "git-utils/src/status.rs";
      enclosing = [];
      members = [] }
  let mod_trust () : module_decl =
    { source = "git-utils/src/lib.rs"; name = "trust";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod trust;"; target = "git-utils/src/trust.rs";
      enclosing = [];
      members = [] }
  let mod_worktree () : module_decl =
    { source = "git-utils/src/lib.rs"; name = "worktree";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod worktree;"; target = "git-utils/src/worktree.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_apply ();
    mod_baseline ();
    mod_branch ();
    mod_errors ();
    mod_fsmonitor ();
    mod_git_process ();
    mod_info ();
    mod_operations ();
    mod_platform ();
    mod_status ();
    mod_trust ();
    mod_worktree ();
  ]
end

module GitUtilsSrcStatus = struct
  let mod_tests () : module_decl =
    { source = "git-utils/src/status.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"status_tests.rs\"]"];
      header = "mod tests;"; target = "git-utils/src/status_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module GitUtilsSrcWorktree = struct
  let mod_tests () : module_decl =
    { source = "git-utils/src/worktree.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"worktree_tests.rs\"]"];
      header = "mod tests;"; target = "git-utils/src/worktree_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module ExtGoalSrcLib = struct
  let mod_accounting () : module_decl =
    { source = "ext/goal/src/lib.rs"; name = "accounting";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod accounting;"; target = "ext/goal/src/accounting.rs";
      enclosing = [];
      members = [] }
  let mod_analytics () : module_decl =
    { source = "ext/goal/src/lib.rs"; name = "analytics";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod analytics;"; target = "ext/goal/src/analytics.rs";
      enclosing = [];
      members = [] }
  let mod_api () : module_decl =
    { source = "ext/goal/src/lib.rs"; name = "api";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod api;"; target = "ext/goal/src/api.rs";
      enclosing = [];
      members = [] }
  let mod_events () : module_decl =
    { source = "ext/goal/src/lib.rs"; name = "events";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod events;"; target = "ext/goal/src/events.rs";
      enclosing = [];
      members = [] }
  let mod_extension () : module_decl =
    { source = "ext/goal/src/lib.rs"; name = "extension";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod extension;"; target = "ext/goal/src/extension.rs";
      enclosing = [];
      members = [] }
  let mod_metrics () : module_decl =
    { source = "ext/goal/src/lib.rs"; name = "metrics";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod metrics;"; target = "ext/goal/src/metrics.rs";
      enclosing = [];
      members = [] }
  let mod_runtime () : module_decl =
    { source = "ext/goal/src/lib.rs"; name = "runtime";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod runtime;"; target = "ext/goal/src/runtime.rs";
      enclosing = [];
      members = [] }
  let mod_steering () : module_decl =
    { source = "ext/goal/src/lib.rs"; name = "steering";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod steering;"; target = "ext/goal/src/steering.rs";
      enclosing = [];
      members = [] }
  let mod_tool () : module_decl =
    { source = "ext/goal/src/lib.rs"; name = "tool";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool;"; target = "ext/goal/src/tool.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_accounting ();
    mod_analytics ();
    mod_api ();
    mod_events ();
    mod_extension ();
    mod_metrics ();
    mod_runtime ();
    mod_steering ();
    mod_tool ();
  ]
end

module ExtGoalTestsAccounting = struct
  let mod_accounting () : module_decl =
    { source = "ext/goal/tests/accounting.rs"; name = "accounting";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"../src/accounting.rs\"]"];
      header = "mod accounting;"; target = "ext/goal/src/accounting.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_accounting ();
  ]
end

module ExtGoalTestsSteering = struct
  let mod_steering () : module_decl =
    { source = "ext/goal/tests/steering.rs"; name = "steering";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"../src/steering.rs\"]"];
      header = "mod steering;"; target = "ext/goal/src/steering.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_steering ();
  ]
end

let all_decls =
  List.concat [
    ToolsSrcCatalogToolMessage.all;
    ToolsSrcCodeMode.all;
    ToolsSrcDynamicTool.all;
    ToolsSrcImageDetail.all;
    ToolsSrcIndirectNamespacePrefixes.all;
    ToolsSrcJsonSchemaCompaction.all;
    ToolsSrcJsonSchemaTypes.all;
    ToolsSrcJsonSchema.all;
    ToolsSrcLib.all;
    ToolsSrcMcpTool.all;
    ToolsSrcOutputSchema.all;
    ToolsSrcRequestPluginInstall.all;
    ToolsSrcResponseHistory.all;
    ToolsSrcResponsesApi.all;
    ToolsSrcToolConfig.all;
    ToolsSrcToolDefinition.all;
    ToolsSrcToolDiscovery.all;
    ToolsSrcToolOutput.all;
    ToolsSrcToolSearch.all;
    ToolsSrcToolSpec.all;
    ApplyPatchSrcFileUpdate.all;
    ApplyPatchSrcInvocation.all;
    ApplyPatchSrcLib.all;
    ApplyPatchSrcSeekSequence.all;
    ApplyPatchSrcStreamingParser.all;
    ApplyPatchTestsAll.all;
    ApplyPatchTestsSuiteMod.all;
    FileSystemSrcLib.all;
    FileSearchSrcLib.all;
    FileSearchSrcLibTests.all;
    FileWatcherSrcLib.all;
    ExecServerProtocolSrcCapabilities.all;
    ExecServerProtocolSrcLib.all;
    ExecServerProtocolSrcNetworkPolicy.all;
    ExecServerProtocolSrcProtocol.all;
    ExecServerProtocolSrcRpc.all;
    ShellCommandSrcBash.all;
    ShellCommandSrcCommandSafetyIsDangerousCommand.all;
    ShellCommandSrcCommandSafetyMod.all;
    ShellCommandSrcCommandSafetyPowershellParser.all;
    ShellCommandSrcCommandSafetyPowershellTreeSitter.all;
    ShellCommandSrcCommandSafetyWindowsDangerousCommands.all;
    ShellCommandSrcLib.all;
    ShellCommandSrcParseCommand.all;
    ShellCommandSrcPowershell.all;
    ShellCommandSrcShellDetect.all;
    ShellCommandSrcShellSnapshot.all;
    ExecpolicySrcAmend.all;
    ExecpolicySrcLib.all;
    ExecpolicySrcSandboxMigration.all;
    GitUtilsSrcApply.all;
    GitUtilsSrcBaseline.all;
    GitUtilsSrcBranch.all;
    GitUtilsSrcFsmonitor.all;
    GitUtilsSrcGitProcess.all;
    GitUtilsSrcInfoRemotes.all;
    GitUtilsSrcInfo.all;
    GitUtilsSrcLib.all;
    GitUtilsSrcStatus.all;
    GitUtilsSrcWorktree.all;
    ExtGoalSrcLib.all;
    ExtGoalTestsAccounting.all;
    ExtGoalTestsSteering.all;
  ]
let total_members = total_members_of all_decls
