(* Completeness deepening round 24 (2026-12-25, tools
   line): named/fn/non-fn/impl/module-declaration/
   re-export/derive/serde layers are closed, so this
   round opens the next sibling-attribute layer --
   every #[cfg(...)] / #![cfg(...)] gate, the
   conditional-compilation surface each owning-crate
   module, fn, import, item, field and statement
   declares.  Masked census over the 18 owning crates
   (upstream 52baeae; string/comment/char-literal
   masked) finds 543 cfg attributes (514 outer + 29
   inner, 258 source files; conditions test 272,
   unix 118, windows 83, not(windows) 19,
   target_os = "macos" 15, target_os = "linux" 10,
   the rest nested all/any/not or codex_bazel;
   owners module 222, fn 120, use 48, statement 47,
   inner 29, item 26, block 20, expression 14,
   field 13, arm 3, variant 1; every attribute
   single-line at line start after indent, no inline
   remainder; 94 headers absent verbatim from prior
   body text, 449 already present in production
   bodies and re-bodied here so the layer denominator
   closes; 1 duplicate (source, header, owner)
   triple bodied as separate bindings).  This module
   bodies the codex-mcp share
   (48 occurrences, 32 files, 5 inner;
   owners module 28, fn 8, inner 5, statement 2, block 2, expression 1, use 1, arm 1; predicate slots
   48: test 35, windows 7, unix 6)
   semantic 1:1: each gate is a real binding
   returning its source, header verbatim (whitespace
   outside string literals collapsed), condition,
   ordered leaf predicates, top combinator, owner
   kind and owner declaration line verbatim
   (whitespace collapsed; inner gates own their
   file).  [eval] evaluates the condition under a
   caller-supplied leaf predicate, as rustc does.
   Host effects stay with the caller via [run]'s
   check callback.  ococ overlap: ococ has no
   cfg-attribute surface; registered only, no
   replacement.  allow/expect/error/instrument/
   cfg_attr attributes and private [use] imports are
   later layers, not claimed. *)

type cfg_gate = {
  source : string; header : string; condition : string;
  predicates : string list; combinator : string;
  owner_kind : string; owner : string; }
let bodied_occurrences = 48
let run ~check gate = check gate
let count_kind kind gates =
  List.length (List.filter (fun g -> g.owner_kind = kind) gates)
let count_combinator comb gates =
  List.length (List.filter (fun g -> g.combinator = comb) gates)
let has_predicate pred gate = List.mem pred gate.predicates
let count_predicate pred gates =
  List.length (List.filter (has_predicate pred) gates)
let total_predicates_of gates =
  List.fold_left (fun acc g -> acc + List.length g.predicates) 0 gates
let is_test_gate gate = has_predicate "test" gate
let is_platform_gate gate =
  List.exists
    (fun p ->
      p = "unix" || p = "windows"
      || (String.length p > 9 && String.sub p 0 9 = "target_os"))
    gate.predicates

(* cfg condition evaluation, upstream grammar: a leaf
   predicate ([test], [unix], [target_os = "macos"]) or
   [all(...)] / [any(...)] / [not(...)] over nested
   conditions.  The caller supplies leaf truth, exactly
   as rustc supplies the target/test configuration. *)
type cfg_expr =
  | Leaf of string
  | All of cfg_expr list
  | Any of cfg_expr list
  | Not of cfg_expr
let parse_condition condition =
  let n = String.length condition in
  let pos = ref 0 in
  let skip () =
    while !pos < n && condition.[!pos] = ' ' do incr pos done
  in
  let ident () =
    skip ();
    let start = !pos in
    while !pos < n
          && (match condition.[!pos] with
              | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' -> true
              | _ -> false)
    do incr pos done;
    String.sub condition start (!pos - start)
  in
  let expect c =
    skip ();
    if !pos < n && condition.[!pos] = c then incr pos
    else failwith ("cfg condition: expected " ^ String.make 1 c)
  in
  let rec expr () =
    let name = ident () in
    skip ();
    if !pos < n && condition.[!pos] = '(' then begin
      incr pos;
      let args = args () in
      expect ')';
      match name with
      | "all" -> All args
      | "any" -> Any args
      | "not" ->
        (match args with
         | [ single ] -> Not single
         | _ -> failwith "cfg condition: not takes one argument")
      | _ -> failwith ("cfg condition: unknown combinator " ^ name)
    end else if !pos < n && condition.[!pos] = '=' then begin
      incr pos; skip (); expect '"';
      let start = !pos in
      while !pos < n && condition.[!pos] <> '"' do incr pos done;
      let value = String.sub condition start (!pos - start) in
      expect '"';
      Leaf (name ^ " = \"" ^ value ^ "\"")
    end else Leaf name
  and args () =
    skip ();
    if !pos < n && condition.[!pos] = ')' then []
    else
      let first = expr () in
      skip ();
      if !pos < n && condition.[!pos] = ',' then begin
        incr pos; first :: args ()
      end else [ first ]
  in
  let parsed = expr () in
  skip ();
  if !pos <> n then failwith "cfg condition: trailing input";
  parsed
let rec eval_expr ~predicate = function
  | Leaf leaf -> predicate leaf
  | All args -> List.for_all (eval_expr ~predicate) args
  | Any args -> List.exists (eval_expr ~predicate) args
  | Not arg -> not (eval_expr ~predicate arg)
let eval ~predicate gate =
  eval_expr ~predicate (parse_condition gate.condition)
let find_owner name gates =
  List.filter
    (fun g ->
      let o = g.owner in
      let rec contains i =
        i + String.length name <= String.length o
        && (String.sub o i (String.length name) = name
            || contains (i + 1))
      in
      contains 0)
    gates

module CodexMcpSrcAgentPluginConfig = struct
  let cfg_has_windows_path_prefix () : cfg_gate =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "statement";
      owner = "let has_windows_path_prefix = matches!(" }
  let cfg_has_windows_path_prefix_2 () : cfg_gate =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[cfg(not(windows))]";
      condition = "not(windows)";
      predicates = ["windows"]; combinator = "not";
      owner_kind = "statement";
      owner = "let has_windows_path_prefix = false;" }
  let cfg_windows_block () : cfg_gate =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "block";
      owner = "{" }
  let cfg_if_let () : cfg_gate =
    { source = "codex-mcp/src/agent_plugin_config.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "expression";
      owner = "if let Some(path) = rendered.strip_prefix(r\"\\\\?\\\") {" }
  let all = [
    cfg_has_windows_path_prefix (); cfg_has_windows_path_prefix_2 ();
    cfg_windows_block (); cfg_if_let ();
  ]
end

module CodexMcpSrcAuth = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/auth.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcAuthChanges = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/auth_changes.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcAuthElicitation = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/auth_elicitation.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcBinding = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/binding.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcBindingTests = struct
  let cfg_os_str_ext () : cfg_gate =
    { source = "codex-mcp/src/binding_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "use";
      owner = "use std::os::unix::ffi::OsStrExt;" }
  let cfg_unix_block () : cfg_gate =
    { source = "codex-mcp/src/binding_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "block";
      owner = "(" }
  let all = [
    cfg_os_str_ext (); cfg_unix_block ();
  ]
end

module CodexMcpSrcCatalog = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/catalog.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcClientCapabilities = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/client_capabilities.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcClientToolCatalog = struct
  let cfg_block_catalog_reads () : cfg_gate =
    { source = "codex-mcp/src/client_tool_catalog.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) async fn block_catalog_reads(&self) -> impl Drop + '_ {" }
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/client_tool_catalog.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_block_catalog_reads (); cfg_tests ();
  ]
end

module CodexMcpSrcClientToolCatalogTests = struct
  let cfg_client_tool_catalog_tests_inner () : cfg_gate =
    { source = "codex-mcp/src/client_tool_catalog_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "codex-mcp/src/client_tool_catalog_tests.rs" }
  let all = [
    cfg_client_tool_catalog_tests_inner ();
  ]
end

module CodexMcpSrcConnectionManager = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/connection_manager.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "pub(crate) mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcConnectionPool = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/connection_pool.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "pub(crate) mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcElicitation = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/elicitation.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcOpenaiDocsSourceAttribution = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/openai_docs_source_attribution.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcPagination = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/pagination.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcParentSocket = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/parent_socket.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcParentSocketTests = struct
  let cfg_parent_socket_tests_inner () : cfg_gate =
    { source = "codex-mcp/src/parent_socket_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "codex-mcp/src/parent_socket_tests.rs" }
  let all = [
    cfg_parent_socket_tests_inner ();
  ]
end

module CodexMcpSrcPluginConfig = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/plugin_config.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcPluginConfigTests = struct
  let cfg_agent_plugin_mcp_rejects_reserved_environment_aliases_case_insensitively () : cfg_gate =
    { source = "codex-mcp/src/plugin_config_tests.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn agent_plugin_mcp_rejects_reserved_environment_aliases_case_insensitively() {" }
  let cfg_agent_plugin_mcp_overlays_windows_environment_case_insensitively () : cfg_gate =
    { source = "codex-mcp/src/plugin_config_tests.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn agent_plugin_mcp_overlays_windows_environment_case_insensitively() {" }
  let cfg_agent_plugin_mcp_resolves_root_before_collapsing_parent_components () : cfg_gate =
    { source = "codex-mcp/src/plugin_config_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn agent_plugin_mcp_resolves_root_before_collapsing_parent_components() {" }
  let cfg_agent_plugin_mcp_rejects_missing_descendant_below_escaping_symlink () : cfg_gate =
    { source = "codex-mcp/src/plugin_config_tests.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn agent_plugin_mcp_rejects_missing_descendant_below_escaping_symlink() {" }
  let cfg_agent_plugin_mcp_rejects_drive_relative_windows_command () : cfg_gate =
    { source = "codex-mcp/src/plugin_config_tests.rs";
      header = "#[cfg(windows)]";
      condition = "windows";
      predicates = ["windows"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "fn agent_plugin_mcp_rejects_drive_relative_windows_command() {" }
  let all = [

    cfg_agent_plugin_mcp_rejects_reserved_environment_aliases_case_insensitively ();
    cfg_agent_plugin_mcp_overlays_windows_environment_case_insensitively ();
    cfg_agent_plugin_mcp_resolves_root_before_collapsing_parent_components ();
    cfg_agent_plugin_mcp_rejects_missing_descendant_below_escaping_symlink ();
    cfg_agent_plugin_mcp_rejects_drive_relative_windows_command ();
  ]
end

module CodexMcpSrcResourceOrigin = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/resource_origin.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcRmcpClient = struct
  let cfg_apps_startup_tests () : cfg_gate =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod apps_startup_tests;" }
  let cfg_provenance_tests () : cfg_gate =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod provenance_tests;" }
  let cfg_some_id () : cfg_gate =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "arm";
      owner = "Some(id) => {" }
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let cfg_credential_policy_tests () : cfg_gate =
    { source = "codex-mcp/src/rmcp_client.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod credential_policy_tests;" }
  let all = [
    cfg_apps_startup_tests (); cfg_provenance_tests (); cfg_some_id ();
    cfg_tests (); cfg_credential_policy_tests ();
  ]
end

module CodexMcpSrcRuntime = struct
  let cfg_apps_tool_refresh_tests () : cfg_gate =
    { source = "codex-mcp/src/runtime.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod apps_tool_refresh_tests;" }
  let cfg_shared_connection_tests () : cfg_gate =
    { source = "codex-mcp/src/runtime.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod shared_connection_tests;" }
  let cfg_desktop_http_client () : cfg_gate =
    { source = "codex-mcp/src/runtime.rs";
      header = "#[cfg(unix)]";
      condition = "unix";
      predicates = ["unix"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn desktop_http_client(" }
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/runtime.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_apps_tool_refresh_tests (); cfg_shared_connection_tests ();
    cfg_desktop_http_client (); cfg_tests ();
  ]
end

module CodexMcpSrcSandboxMetadata = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/sandbox_metadata.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcServer = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/server.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcToolCatalogCache = struct
  let cfg_current_tools () : cfg_gate =
    { source = "codex-mcp/src/tool_catalog_cache.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "fn";
      owner = "pub(crate) fn current_tools(&self) -> Option<Vec<ToolInfo>> {" }
  let all = [
    cfg_current_tools ();
  ]
end

module CodexMcpSrcTrustedAccess = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/trusted_access.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcCodexAppsFileParams = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/codex_apps/file_params.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcConnectionManagerStartupWaitTests = struct
  let cfg_startup_wait_tests_inner () : cfg_gate =
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "codex-mcp/src/connection_manager/startup_wait_tests.rs" }
  let all = [
    cfg_startup_wait_tests_inner ();
  ]
end

module CodexMcpSrcMcpAuth = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/mcp/auth.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "mod tests {" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcMcpMod = struct
  let cfg_tests () : cfg_gate =
    { source = "codex-mcp/src/mcp/mod.rs";
      header = "#[cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "module";
      owner = "pub(crate) mod tests;" }
  let all = [
    cfg_tests ();
  ]
end

module CodexMcpSrcRmcpClientAppsStartupTests = struct
  let cfg_apps_startup_tests_inner () : cfg_gate =
    { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "codex-mcp/src/rmcp_client/apps_startup_tests.rs" }
  let all = [
    cfg_apps_startup_tests_inner ();
  ]
end

module CodexMcpSrcRuntimeAppsToolRefreshTests = struct
  let cfg_apps_tool_refresh_tests_inner () : cfg_gate =
    { source = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs";
      header = "#![cfg(test)]";
      condition = "test";
      predicates = ["test"]; combinator = "leaf";
      owner_kind = "inner";
      owner = "codex-mcp/src/runtime/apps_tool_refresh_tests.rs" }
  let all = [
    cfg_apps_tool_refresh_tests_inner ();
  ]
end

let all_gates =
  CodexMcpSrcAgentPluginConfig.all @ CodexMcpSrcAuth.all @ CodexMcpSrcAuthChanges.all @ CodexMcpSrcAuthElicitation.all @ CodexMcpSrcBinding.all @ CodexMcpSrcBindingTests.all @ CodexMcpSrcCatalog.all @ CodexMcpSrcClientCapabilities.all @ CodexMcpSrcClientToolCatalog.all @ CodexMcpSrcClientToolCatalogTests.all @ CodexMcpSrcConnectionManager.all @ CodexMcpSrcConnectionPool.all @ CodexMcpSrcElicitation.all @ CodexMcpSrcOpenaiDocsSourceAttribution.all @ CodexMcpSrcPagination.all @ CodexMcpSrcParentSocket.all @ CodexMcpSrcParentSocketTests.all @ CodexMcpSrcPluginConfig.all @ CodexMcpSrcPluginConfigTests.all @ CodexMcpSrcResourceOrigin.all @ CodexMcpSrcRmcpClient.all @ CodexMcpSrcRuntime.all @ CodexMcpSrcSandboxMetadata.all @ CodexMcpSrcServer.all @ CodexMcpSrcToolCatalogCache.all @ CodexMcpSrcTrustedAccess.all @ CodexMcpSrcCodexAppsFileParams.all @ CodexMcpSrcConnectionManagerStartupWaitTests.all @ CodexMcpSrcMcpAuth.all @ CodexMcpSrcMcpMod.all @ CodexMcpSrcRmcpClientAppsStartupTests.all @ CodexMcpSrcRuntimeAppsToolRefreshTests.all
let total_predicates = total_predicates_of all_gates
