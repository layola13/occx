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
   module bodies the codex-mcp share
   (77 occurrences) semantic 1:1: each declaration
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
let bodied_occurrences = 77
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


module CodexMcpSrcAuth = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/auth.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"auth_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/auth_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcAuthChanges = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/auth_changes.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"auth_changes_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/auth_changes_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcAuthElicitation = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/auth_elicitation.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq"; "fn auth_failure_result";
        "fn parses_auth_failure_from_trusted_connector_metadata";
        "fn rejects_missing_or_mismatched_connector_ids";
        "fn detects_auth_failure_without_an_install_url";
        "fn auth_failure_detection_requires_trusted_connector_identity_and_auth_flag";
        "fn detects_each_supported_connector_auth_reason"; "fn builds_url_elicitation_payload";
        "fn builds_auth_elicitation_plan"] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcBinding = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/binding.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"binding_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/binding_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcCatalog = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/catalog.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"catalog_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/catalog_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcClientCapabilities = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/client_capabilities.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"client_capabilities_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/client_capabilities_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcClientToolCatalog = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/client_tool_catalog.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"client_tool_catalog_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/client_tool_catalog_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcCodexAppsFileParams = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/codex_apps/file_params.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"file_params_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/codex_apps/file_params_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcCodexApps = struct
  let mod_file_params () : module_decl =
    { source = "codex-mcp/src/codex_apps.rs"; name = "file_params";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod file_params;"; target = "codex-mcp/src/codex_apps/file_params.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_file_params ();
  ]
end

module CodexMcpSrcConnectionManager = struct
  let mod_network_policy () : module_decl =
    { source = "codex-mcp/src/connection_manager.rs"; name = "network_policy";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"connection_manager/network_policy.rs\"]"];
      header = "mod network_policy;"; target = "codex-mcp/src/connection_manager/network_policy.rs";
      enclosing = [];
      members = [] }
  let mod_required () : module_decl =
    { source = "codex-mcp/src/connection_manager.rs"; name = "required";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"connection_manager/required.rs\"]"];
      header = "mod required;"; target = "codex-mcp/src/connection_manager/required.rs";
      enclosing = [];
      members = [] }
  let mod_resources () : module_decl =
    { source = "codex-mcp/src/connection_manager.rs"; name = "resources";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"connection_manager/resources.rs\"]"];
      header = "mod resources;"; target = "codex-mcp/src/connection_manager/resources.rs";
      enclosing = [];
      members = [] }
  let mod_startup () : module_decl =
    { source = "codex-mcp/src/connection_manager.rs"; name = "startup";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"connection_manager/startup.rs\"]"];
      header = "mod startup;"; target = "codex-mcp/src/connection_manager/startup.rs";
      enclosing = [];
      members = [] }
  let mod_status () : module_decl =
    { source = "codex-mcp/src/connection_manager.rs"; name = "status";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"connection_manager/status.rs\"]"];
      header = "mod status;"; target = "codex-mcp/src/connection_manager/status.rs";
      enclosing = [];
      members = [] }
  let mod_tool_catalog () : module_decl =
    { source = "codex-mcp/src/connection_manager.rs"; name = "tool_catalog";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"connection_manager/tool_catalog.rs\"]"];
      header = "mod tool_catalog;"; target = "codex-mcp/src/connection_manager/tool_catalog.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/connection_manager.rs"; name = "tests";
      visibility = "pub(crate)"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"connection_manager_tests.rs\"]"];
      header = "pub(crate) mod tests;"; target = "codex-mcp/src/connection_manager_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_network_policy ();
    mod_required ();
    mod_resources ();
    mod_startup ();
    mod_status ();
    mod_tool_catalog ();
    mod_tests ();
  ]
end

module CodexMcpSrcConnectionManagerTests = struct
  let mod_network_policy_tests () : module_decl =
    { source = "codex-mcp/src/connection_manager_tests.rs"; name = "network_policy_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"connection_manager/network_policy_tests.rs\"]"];
      header = "mod network_policy_tests;"; target = "codex-mcp/src/connection_manager/network_policy_tests.rs";
      enclosing = [];
      members = [] }
  let mod_startup_wait_tests () : module_decl =
    { source = "codex-mcp/src/connection_manager_tests.rs"; name = "startup_wait_tests";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"connection_manager/startup_wait_tests.rs\"]"];
      header = "mod startup_wait_tests;"; target = "codex-mcp/src/connection_manager/startup_wait_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_network_policy_tests ();
    mod_startup_wait_tests ();
  ]
end

module CodexMcpSrcConnectionPool = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/connection_pool.rs"; name = "tests";
      visibility = "pub(crate)"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"connection_pool_tests.rs\"]"];
      header = "pub(crate) mod tests;"; target = "codex-mcp/src/connection_pool_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcElicitation = struct
  let mod_user_verification_elicitation () : module_decl =
    { source = "codex-mcp/src/elicitation.rs"; name = "user_verification_elicitation";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"user_verification_elicitation.rs\"]"];
      header = "mod user_verification_elicitation;"; target = "codex-mcp/src/user_verification_elicitation.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/elicitation.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"elicitation_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/elicitation_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_user_verification_elicitation ();
    mod_tests ();
  ]
end

module CodexMcpSrcLib = struct
  let mod_auth () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "auth";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod auth;"; target = "codex-mcp/src/auth.rs";
      enclosing = [];
      members = [] }
  let mod_auth_changes () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "auth_changes";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod auth_changes;"; target = "codex-mcp/src/auth_changes.rs";
      enclosing = [];
      members = [] }
  let mod_auth_elicitation () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "auth_elicitation";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod auth_elicitation;"; target = "codex-mcp/src/auth_elicitation.rs";
      enclosing = [];
      members = [] }
  let mod_binding () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "binding";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod binding;"; target = "codex-mcp/src/binding.rs";
      enclosing = [];
      members = [] }
  let mod_binding_clients () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "binding_clients";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod binding_clients;"; target = "codex-mcp/src/binding_clients.rs";
      enclosing = [];
      members = [] }
  let mod_catalog () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "catalog";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod catalog;"; target = "codex-mcp/src/catalog.rs";
      enclosing = [];
      members = [] }
  let mod_client_capabilities () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "client_capabilities";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod client_capabilities;"; target = "codex-mcp/src/client_capabilities.rs";
      enclosing = [];
      members = [] }
  let mod_client_tool_catalog () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "client_tool_catalog";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod client_tool_catalog;"; target = "codex-mcp/src/client_tool_catalog.rs";
      enclosing = [];
      members = [] }
  let mod_codex_apps () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "codex_apps";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod codex_apps;"; target = "codex-mcp/src/codex_apps.rs";
      enclosing = [];
      members = [] }
  let mod_connection_manager () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "connection_manager";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod connection_manager;"; target = "codex-mcp/src/connection_manager.rs";
      enclosing = [];
      members = [] }
  let mod_connection_pool () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "connection_pool";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod connection_pool;"; target = "codex-mcp/src/connection_pool.rs";
      enclosing = [];
      members = [] }
  let mod_elicitation () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "elicitation";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod elicitation;"; target = "codex-mcp/src/elicitation.rs";
      enclosing = [];
      members = [] }
  let mod_ema_account () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "ema_account";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ema_account;"; target = "codex-mcp/src/ema_account.rs";
      enclosing = [];
      members = [] }
  let mod_ema_auth () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "ema_auth";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ema_auth;"; target = "codex-mcp/src/ema_auth.rs";
      enclosing = [];
      members = [] }
  let mod_ema_token_source () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "ema_token_source";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod ema_token_source;"; target = "codex-mcp/src/ema_token_source.rs";
      enclosing = [];
      members = [] }
  let mod_event_stream () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "event_stream";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod event_stream;"; target = "codex-mcp/src/event_stream.rs";
      enclosing = [];
      members = [] }
  let mod_executor_environment_http_client () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "executor_environment_http_client";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod executor_environment_http_client;"; target = "codex-mcp/src/executor_environment_http_client.rs";
      enclosing = [];
      members = [] }
  let mod_mcp () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "mcp";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod mcp;"; target = "codex-mcp/src/mcp/mod.rs";
      enclosing = [];
      members = [] }
  let mod_openai_docs_source_attribution () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "openai_docs_source_attribution";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod openai_docs_source_attribution;"; target = "codex-mcp/src/openai_docs_source_attribution.rs";
      enclosing = [];
      members = [] }
  let mod_pagination () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "pagination";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod pagination;"; target = "codex-mcp/src/pagination.rs";
      enclosing = [];
      members = [] }
  let mod_parent_socket () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "parent_socket";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod parent_socket;"; target = "codex-mcp/src/parent_socket.rs";
      enclosing = [];
      members = [] }
  let mod_plugin_config () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "plugin_config";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod plugin_config;"; target = "codex-mcp/src/plugin_config.rs";
      enclosing = [];
      members = [] }
  let mod_resource_client () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "resource_client";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod resource_client;"; target = "codex-mcp/src/resource_client.rs";
      enclosing = [];
      members = [] }
  let mod_resource_origin () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "resource_origin";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod resource_origin;"; target = "codex-mcp/src/resource_origin.rs";
      enclosing = [];
      members = [] }
  let mod_rmcp_client () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "rmcp_client";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod rmcp_client;"; target = "codex-mcp/src/rmcp_client.rs";
      enclosing = [];
      members = [] }
  let mod_runtime () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "runtime";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod runtime;"; target = "codex-mcp/src/runtime.rs";
      enclosing = [];
      members = [] }
  let mod_sandbox_executable () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "sandbox_executable";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod sandbox_executable;"; target = "codex-mcp/src/sandbox_executable.rs";
      enclosing = [];
      members = [] }
  let mod_sandbox_metadata () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "sandbox_metadata";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod sandbox_metadata;"; target = "codex-mcp/src/sandbox_metadata.rs";
      enclosing = [];
      members = [] }
  let mod_server () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "server";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod server;"; target = "codex-mcp/src/server.rs";
      enclosing = [];
      members = [] }
  let mod_server_key () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "server_key";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod server_key;"; target = "codex-mcp/src/server_key.rs";
      enclosing = [];
      members = [] }
  let mod_tool_catalog_cache () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "tool_catalog_cache";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_catalog_cache;"; target = "codex-mcp/src/tool_catalog_cache.rs";
      enclosing = [];
      members = [] }
  let mod_tool_request_meta () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "tool_request_meta";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod tool_request_meta;"; target = "codex-mcp/src/tool_request_meta.rs";
      enclosing = [];
      members = [] }
  let mod_tools () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "tools";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod tools;"; target = "codex-mcp/src/tools.rs";
      enclosing = [];
      members = [] }
  let mod_trusted_access () : module_decl =
    { source = "codex-mcp/src/lib.rs"; name = "trusted_access";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod trusted_access;"; target = "codex-mcp/src/trusted_access.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_auth ();
    mod_auth_changes ();
    mod_auth_elicitation ();
    mod_binding ();
    mod_binding_clients ();
    mod_catalog ();
    mod_client_capabilities ();
    mod_client_tool_catalog ();
    mod_codex_apps ();
    mod_connection_manager ();
    mod_connection_pool ();
    mod_elicitation ();
    mod_ema_account ();
    mod_ema_auth ();
    mod_ema_token_source ();
    mod_event_stream ();
    mod_executor_environment_http_client ();
    mod_mcp ();
    mod_openai_docs_source_attribution ();
    mod_pagination ();
    mod_parent_socket ();
    mod_plugin_config ();
    mod_resource_client ();
    mod_resource_origin ();
    mod_rmcp_client ();
    mod_runtime ();
    mod_sandbox_executable ();
    mod_sandbox_metadata ();
    mod_server ();
    mod_server_key ();
    mod_tool_catalog_cache ();
    mod_tool_request_meta ();
    mod_tools ();
    mod_trusted_access ();
  ]
end

module CodexMcpSrcMcpAuth = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/mcp/auth.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use anyhow::anyhow"; "use pretty_assertions::assert_eq";
        "use super::McpOAuthScopesSource"; "use super::OAuthProviderError";
        "use super::ResolvedMcpOAuthScopes"; "use super::resolve_oauth_callback";
        "use super::resolve_oauth_scopes"; "use super::should_retry_without_scopes";
        "fn callback_resolution_preserves_registered_and_legacy_clients";
        "fn resolve_oauth_scopes_prefers_explicit";
        "fn resolve_oauth_scopes_prefers_configured_over_discovered";
        "fn resolve_oauth_scopes_uses_discovered_when_needed";
        "fn resolve_oauth_scopes_preserves_explicitly_empty_configured_scopes";
        "fn resolve_oauth_scopes_falls_back_to_empty";
        "fn should_retry_without_scopes_only_for_discovered_provider_errors"] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcMcpMod = struct
  let mod_auth () : module_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; name = "auth";
      visibility = "pub(crate)"; kind = File;
      attributes = [];
      header = "pub(crate) mod auth;"; target = "codex-mcp/src/mcp/auth.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/mcp/mod.rs"; name = "tests";
      visibility = "pub(crate)"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"mod_tests.rs\"]"];
      header = "pub(crate) mod tests;"; target = "codex-mcp/src/mcp/mod_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_auth ();
    mod_tests ();
  ]
end

module CodexMcpSrcOpenaiDocsSourceAttribution = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/openai_docs_source_attribution.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"openai_docs_source_attribution_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/openai_docs_source_attribution_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcPagination = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/pagination.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"pagination_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/pagination_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcParentSocket = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/parent_socket.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"parent_socket_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/parent_socket_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcPluginConfig = struct
  let mod_agent_plugin_config () : module_decl =
    { source = "codex-mcp/src/plugin_config.rs"; name = "agent_plugin_config";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"agent_plugin_config.rs\"]"];
      header = "mod agent_plugin_config;"; target = "codex-mcp/src/agent_plugin_config.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/plugin_config.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"plugin_config_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/plugin_config_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_agent_plugin_config ();
    mod_tests ();
  ]
end

module CodexMcpSrcResourceOrigin = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/resource_origin.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use pretty_assertions::assert_eq"; "use serde_json::json";
        "fn hosted_links_use_the_returning_account_and_leave_widgets_alone"] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcRmcpClient = struct
  let mod_managed_client () : module_decl =
    { source = "codex-mcp/src/rmcp_client.rs"; name = "managed_client";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"rmcp_client/managed_client.rs\"]"];
      header = "mod managed_client;"; target = "codex-mcp/src/rmcp_client/managed_client.rs";
      enclosing = [];
      members = [] }
  let mod_status () : module_decl =
    { source = "codex-mcp/src/rmcp_client.rs"; name = "status";
      visibility = "private"; kind = File;
      attributes = ["#[path = \"rmcp_client/status.rs\"]"];
      header = "mod status;"; target = "codex-mcp/src/rmcp_client/status.rs";
      enclosing = [];
      members = [] }
  let mod_apps_startup_tests () : module_decl =
    { source = "codex-mcp/src/rmcp_client.rs"; name = "apps_startup_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"rmcp_client/apps_startup_tests.rs\"]"];
      header = "mod apps_startup_tests;"; target = "codex-mcp/src/rmcp_client/apps_startup_tests.rs";
      enclosing = [];
      members = [] }
  let mod_provenance_tests () : module_decl =
    { source = "codex-mcp/src/rmcp_client.rs"; name = "provenance_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"rmcp_client/provenance_tests.rs\"]"];
      header = "mod provenance_tests;"; target = "codex-mcp/src/rmcp_client/provenance_tests.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/rmcp_client.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use super::*"; "use codex_protocol::mcp::MCP_APP_UI_EXTENSION_ID";
        "use codex_protocol::mcp::OPENAI_FORM_EXTENSION_ID"; "use pretty_assertions::assert_eq";
        "use rmcp::model::JsonObject"; "use rmcp::model::MetaObject";
        "use rmcp::transport::auth::AuthError";
        "fn discovery_tags_follow_session_default_and_transport";
        "fn failed_startup_timing_does_not_describe_a_recovered_connection";
        "fn startup_outcome_error_identifies_authentication_required";
        "fn missing_server_implementation_uses_configured_server_name";
        "fn advertised_server_implementation_takes_precedence_over_configured_name";
        "fn mcp_initialize_advertises_client_extensions"; "fn tool_with_connector_meta";
        "fn custom_mcp_connector_metadata_is_stripped";
        "fn codex_apps_connector_metadata_is_preserved"] }
  let mod_credential_policy_tests () : module_decl =
    { source = "codex-mcp/src/rmcp_client.rs"; name = "credential_policy_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"rmcp_client_credential_policy_tests.rs\"]"];
      header = "mod credential_policy_tests;"; target = "codex-mcp/src/rmcp_client_credential_policy_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_managed_client ();
    mod_status ();
    mod_apps_startup_tests ();
    mod_provenance_tests ();
    mod_tests ();
    mod_credential_policy_tests ();
  ]
end

module CodexMcpSrcRuntime = struct
  let mod_apps_tool_refresh_tests () : module_decl =
    { source = "codex-mcp/src/runtime.rs"; name = "apps_tool_refresh_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"runtime/apps_tool_refresh_tests.rs\"]"];
      header = "mod apps_tool_refresh_tests;"; target = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs";
      enclosing = [];
      members = [] }
  let mod_status () : module_decl =
    { source = "codex-mcp/src/runtime.rs"; name = "status";
      visibility = "private"; kind = File;
      attributes = [];
      header = "mod status;"; target = "codex-mcp/src/runtime/status.rs";
      enclosing = [];
      members = [] }
  let mod_shared_connection_tests () : module_decl =
    { source = "codex-mcp/src/runtime.rs"; name = "shared_connection_tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"runtime_shared_connection_tests.rs\"]"];
      header = "mod shared_connection_tests;"; target = "codex-mcp/src/runtime_shared_connection_tests.rs";
      enclosing = [];
      members = [] }
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/runtime.rs"; name = "tests";
      visibility = "private"; kind = Inline;
      attributes = ["#[cfg(test)]"];
      header = "mod tests {"; target = "";
      enclosing = [];
      members = ["use codex_utils_path_uri::PathUri"; "use std::collections::HashMap";
        "use codex_config::DEFAULT_MCP_SERVER_ENVIRONMENT_ID"; "use codex_config::McpServerConfig";
        "use codex_config::McpServerTransportConfig"; "use codex_exec_server::EnvironmentManager";
        "use codex_exec_server_test_support::environment_manager_without_environments";
        "use codex_utils_path_uri::LegacyAppPathString"; "use pretty_assertions::assert_eq";
        "use super::*"; "use crate::McpServerPermissions"; "fn stdio_server";
        "fn publication_gate_opens_only_for_the_winning_candidate";
        "fn cached_bindings_follow_the_clients_catalog_revision";
        "fn cached_bindings_are_scoped_to_the_published_runtime"; "fn http_server";
        "fn local_stdio_requires_local_stdio_availability";
        "fn local_http_does_not_require_local_stdio_availability";
        "fn http_headers_helper_requires_a_host_runtime";
        "fn local_http_client_is_shared_across_resolution_and_context_clones";
        "fn unknown_explicit_environment_is_rejected";
        "fn explicit_remote_stdio_and_http_accept_named_environment";
        "fn remote_stdio_accepts_foreign_absolute_cwd";
        "fn local_stdio_accepts_local_environment_when_available"] }
  let all = [
    mod_apps_tool_refresh_tests ();
    mod_status ();
    mod_shared_connection_tests ();
    mod_tests ();
  ]
end

module CodexMcpSrcSandboxMetadata = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/sandbox_metadata.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"sandbox_metadata_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/sandbox_metadata_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcServer = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/server.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"server_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/server_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

module CodexMcpSrcTrustedAccess = struct
  let mod_tests () : module_decl =
    { source = "codex-mcp/src/trusted_access.rs"; name = "tests";
      visibility = "private"; kind = File;
      attributes = ["#[cfg(test)]"; "#[path = \"trusted_access_tests.rs\"]"];
      header = "mod tests;"; target = "codex-mcp/src/trusted_access_tests.rs";
      enclosing = [];
      members = [] }
  let all = [
    mod_tests ();
  ]
end

let all_decls =
  List.concat [
    CodexMcpSrcAuth.all;
    CodexMcpSrcAuthChanges.all;
    CodexMcpSrcAuthElicitation.all;
    CodexMcpSrcBinding.all;
    CodexMcpSrcCatalog.all;
    CodexMcpSrcClientCapabilities.all;
    CodexMcpSrcClientToolCatalog.all;
    CodexMcpSrcCodexAppsFileParams.all;
    CodexMcpSrcCodexApps.all;
    CodexMcpSrcConnectionManager.all;
    CodexMcpSrcConnectionManagerTests.all;
    CodexMcpSrcConnectionPool.all;
    CodexMcpSrcElicitation.all;
    CodexMcpSrcLib.all;
    CodexMcpSrcMcpAuth.all;
    CodexMcpSrcMcpMod.all;
    CodexMcpSrcOpenaiDocsSourceAttribution.all;
    CodexMcpSrcPagination.all;
    CodexMcpSrcParentSocket.all;
    CodexMcpSrcPluginConfig.all;
    CodexMcpSrcResourceOrigin.all;
    CodexMcpSrcRmcpClient.all;
    CodexMcpSrcRuntime.all;
    CodexMcpSrcSandboxMetadata.all;
    CodexMcpSrcServer.all;
    CodexMcpSrcTrustedAccess.all;
  ]
let total_members = total_members_of all_decls
