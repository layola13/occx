(* Completeness deepening round 16 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for codex-mcp catalog/plugin/binding/client/server tests
   (105 occurrences).  Round 15 left 1,615 absent
   (rmcp-client 664, core/tools 591, codex-mcp 360);
   this round bodies codex-mcp completely (360).
   Each upstream test/helper fn is a real binding
   returning its scenario: source, test/async/
   should_panic flags, subject calls in first-use
   order (capped at 20) and the ordered assertion
   steps with upstream argument text verbatim
   (whitespace outside string literals collapsed;
   assert_* helper calls are Assert steps, .expect
   messages are Expect steps).  Host effects stay
   with the caller via [run]'s check callback. *)
type assertion_kind =
  | Assert | Assert_eq | Assert_ne | Assert_matches
  | Assert_snapshot | Expect | Panic
type scenario = {
  name : string; source : string; is_test : bool;
  is_async : bool; should_panic : bool;
  calls : string list;
  steps : (assertion_kind * string) list; }
let bodied_occurrences = 105
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)

module CodexMcpSrcCatalogTests = struct
  let plugin_source () : scenario =
    { name = "plugin_source"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "Plugin"; "plugin" ];
      steps = [] }
  let selected_plugin_source () : scenario =
    { name = "selected_plugin_source"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "SelectedPlugin"; "plugin" ];
      steps = [] }
  let compatibility_source () : scenario =
    { name = "compatibility_source"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "to_string" ];
      steps = [] }
  let extension_source () : scenario =
    { name = "extension_source"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "to_string" ];
      steps = [] }
  let executor_credential_policy_survives_catalog_rebuilds_and_materialization () : scenario =
    { name = "executor_credential_policy_survives_catalog_rebuilds_and_materialization"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "server"; "to_string"; "builder"; "register"; "from_executor_config"; "clone"; "build"; "from_config"; "in_environment"; "to_builder"; "with_materialized_servers"; "configured_servers"; "unwrap"; "credential_policy"; "has_same_servers"; "unscoped" ];
      steps = [ (Assert_eq, "catalog.server(&executor_key).unwrap(), executor.server(&executor_key).unwrap(),");
        (Assert_eq, "catalog.server(&executor_key).unwrap().credential_policy(), McpCredentialPolicy::ExecutorOnly,");
        (Assert, "!catalog.has_same_servers(&host)");
        (Assert_eq, "host.server(&McpServerKey::unscoped(\"docs\")) .unwrap() .credential_policy(), McpCredentialPolicy::HostFallbackAllowed,") ] }
  let materialized_server_requires_catalog_registration () : scenario =
    { name = "materialized_server_requires_catalog_registration"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = true;
      calls = [ "default"; "from_value"; "json"; "expect"; "with_materialized_servers"; "from"; "to_string" ];
      steps = [ (Expect, "valid MCP server config") ] }
  let selected_plugin_credential_policy_follows_origin_and_survives_catalog_rebuild () : scenario =
    { name = "selected_plugin_credential_policy_follows_origin_and_survives_catalog_rebuild"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_value"; "json"; "expect"; "to_string"; "server"; "in_environment"; "builder"; "register"; "from_selected_plugin"; "plugin"; "build"; "to_builder"; "with_materialized_servers"; "configured_servers"; "unwrap"; "source"; "selected_plugin_source"; "credential_policy" ];
      steps = [ (Expect, "valid stdio server");
        (Assert_eq, "registration.source(), &selected_plugin_source(\"selected-root\")");
        (Assert_eq, "registration.credential_policy(), expected_policy");
        (Assert_eq, "registration, catalog.server(&key).unwrap()") ] }
  let plugin_host_root_is_retained_in_catalog_identity () : scenario =
    { name = "plugin_host_root_is_retained_in_catalog_identity"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse"; "expect"; "builder"; "register"; "from_plugin"; "to_string"; "plugin"; "with_host_root"; "server"; "build"; "catalog_for_root"; "clone"; "Some"; "Plugin"; "in_environment"; "map"; "host_root"; "has_same_servers" ];
      steps = [ (Expect, "valid plugin root URI");
        (Expect, "valid plugin root URI");
        (Panic, "\"expected host-discovered plugin registration\"");
        (Assert_eq, "attribution.host_root(), Some(&original_root)");
        (Assert, "!original.has_same_servers(&replacement)") ] }
  let ema_policy_survives_rebuilds_and_rebinds_materialized_servers () : scenario =
    { name = "ema_policy_survives_rebuilds_and_rebinds_materialized_servers"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "to_string"; "builder"; "enable_ema"; "clone"; "build"; "has_same_servers"; "default"; "to_builder"; "server"; "register"; "from_config"; "configured_servers"; "get_mut"; "expect"; "with_materialized_servers"; "unscoped"; "config"; "ema_registration"; "idp"; "server_url" ];
      steps = [ (Assert, "!enabled_empty.has_same_servers(&ResolvedMcpCatalog::default())");
        (Assert, "original.has_same_servers(&original.to_builder().build())");
        (Expect, "EMA server");
        (Panic, "\"expected HTTP server\"");
        (Expect, "materialized EMA server");
        (Expect, "finalized EMA registration");
        (Assert_eq, "( config.enabled, registration.idp(), registration.server_url() ), (true, &idp, \"https://resource.example/revised\")");
        (Expect, "denied EMA server");
        (Assert_eq, "(config.enabled, config.ema_registration()), (false, None)") ] }
  let rejected_plugin_ema_registration_does_not_veto_hosted_apps () : scenario =
    { name = "rejected_plugin_ema_registration_does_not_veto_hosted_apps"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "server"; "builder"; "register"; "from_plugin"; "to_string"; "plugin"; "build"; "in_environment"; "unwrap"; "config"; "with_materialized_servers"; "configured_servers"; "to_builder"; "from_hosted_apps"; "clone"; "unscoped" ];
      steps = [ (Assert, "!catalog .server(&McpServerKey::in_environment( DEFAULT_MCP_SERVER_ENVIRONMENT_ID, CODEX_APPS_MCP_SERVER_NAME )) .unwrap() .config() .enabled");
        (Assert_eq, "builder .build() .server(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) .unwrap() .config(), &expected,") ] }
  let source_precedence_preserves_the_winning_registration () : scenario =
    { name = "source_precedence_preserves_the_winning_registration"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "server"; "builder"; "register"; "from_extension"; "to_string"; "clone"; "from_plugin"; "plugin"; "from_compatibility"; "from_config"; "build"; "unscoped"; "expect"; "source"; "config"; "plugin_attributions_by_server"; "is_empty"; "conflicts"; "extension_source"; "plugin_source" ];
      steps = [ (Expect, "resolved server");
        (Assert_eq, "resolved.source(), &McpServerSource::Extension { id: \"hosted\".to_string(), host_owned_apps: false, }");
        (Assert_eq, "resolved.config(), &extension");
        (Assert, "catalog.plugin_attributions_by_server().is_empty()");
        (Assert_eq, "catalog.conflicts(), &[McpServerConflict { server_key: McpServerKey::unscoped(\"docs\"), outcome: register(extension_source(\"hosted\")), contenders: vec![ register(plugin_source(\"other-plugin@test\")), register(plugin_source(\"plugin@test\")), ], }]") ] }
  let disabled_veto_only_disables_the_winning_registration () : scenario =
    { name = "disabled_veto_only_disables_the_winning_registration"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "server"; "clone"; "builder"; "register"; "from_extension"; "to_string"; "disable"; "build"; "unscoped"; "expect"; "config" ];
      steps = [ (Expect, "resolved server");
        (Assert_eq, "actual, expected") ] }
  let disabled_winner_remains_a_veto_when_the_catalog_is_extended () : scenario =
    { name = "disabled_winner_remains_a_veto_when_the_catalog_is_extended"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "server"; "builder"; "register"; "from_config"; "to_string"; "build"; "to_builder"; "from_extension"; "unscoped"; "Some"; "extension_source" ];
      steps = [ (Assert_eq, "resolved.server(&McpServerKey::unscoped(\"docs\")), Some(&super::ResolvedMcpServer { key: McpServerKey::unscoped(\"docs\"), source: extension_source(\"hosted\"), config: expected, credential_policy: McpCredentialPolicy::HostFallbackAllowed, protocol_mode: None, request_auth_provider: None, request_hook: None, })") ] }
  let disabled_discovered_plugin_remains_a_veto_for_runtime_overlays () : scenario =
    { name = "disabled_discovered_plugin_remains_a_veto_for_runtime_overlays"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "server"; "builder"; "register"; "from_plugin"; "to_string"; "plugin"; "build"; "to_builder"; "set_exposure"; "from_selected_plugin"; "clone"; "in_environment"; "map"; "Some"; "from_extension"; "unscoped"; "extension_source" ];
      steps = [ (Assert_eq, "catalog.server(&scoped_key).map(ResolvedMcpServer::config), Some(&scoped_config),");
        (Assert_eq, "resolved.server(&McpServerKey::unscoped(\"docs\")), Some(&super::ResolvedMcpServer { key: McpServerKey::unscoped(\"docs\"), source: extension_source(\"hosted\"), config: expected, credential_policy: McpCredentialPolicy::HostFallbackAllowed, protocol_mode: None, request_auth_provider: None, request_hook: None, })") ] }
  let earlier_plugin_wins_with_an_explicit_conflict () : scenario =
    { name = "earlier_plugin_wins_with_an_explicit_conflict"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "builder"; "register"; "from_plugin"; "to_string"; "plugin"; "server"; "build"; "plugin_attributions_by_server"; "from"; "in_environment"; "conflicts"; "unscoped"; "plugin_source" ];
      steps = [ (Assert_eq, "catalog.plugin_attributions_by_server(), HashMap::from([( McpServerKey::in_environment(DEFAULT_MCP_SERVER_ENVIRONMENT_ID, \"docs\"), plugin(\"alpha@test\") )])");
        (Assert_eq, "catalog.conflicts(), &[McpServerConflict { server_key: McpServerKey::unscoped(\"docs\"), outcome: register(plugin_source(\"alpha@test\")), contenders: vec![ register(plugin_source(\"beta@test\")), register(plugin_source(\"alpha@test\")), ], }]") ] }
  let selected_plugins_override_discovered_plugins_but_not_config () : scenario =
    { name = "selected_plugins_override_discovered_plugins_but_not_config"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "in_environment"; "server"; "Some"; "builder"; "register"; "from_plugin"; "to_string"; "plugin"; "from_selected_plugin"; "clone"; "build"; "selected_plugin_source"; "plugin_attributions_by_server"; "from"; "conflicts"; "unscoped"; "with_materialized_servers"; "to_builder"; "from_config"; "set_exposure" ];
      steps = [ (Assert_eq, "catalog.server(&selected_key), Some(&super::ResolvedMcpServer { key: selected_key.clone(), source: selected_plugin_source(\"selected-alpha\"), config: selected, credential_policy: McpCredentialPolicy::HostFallbackAllowed, protocol_mode: None, request_auth_provider: None, request_hook: None, })");
        (Assert_eq, "catalog.plugin_attributions_by_server(), HashMap::from([(selected_key.clone(), plugin(\"selected-alpha\"))])");
        (Assert_eq, "catalog.conflicts(), &[McpServerConflict { server_key: McpServerKey::unscoped(\"docs\"), outcome: register(selected_plugin_source(\"selected-alpha\")), contenders: vec![ register(selected_plugin_source(\"selected-beta\")), register(selected_plugin_source(\"selected-alpha\")), ], }]");
        (Assert_eq, "catalog.server(&selected_key), Some(&super::ResolvedMcpServer { key: selected_key, source: selected_plugin_source(\"selected-alpha\"), config: refreshed, credential_policy: McpCredentialPolicy::HostFallbackAllowed, protocol_mode: None, request_auth_provider: None, request_hook: None, })");
        (Assert_eq, "catalog.server(&McpServerKey::unscoped(\"docs\")), Some(&super::ResolvedMcpServer { key: McpServerKey::unscoped(\"docs\"), source: McpServerSource::Config, config: configured, credential_policy: McpCredentialPolicy::HostFallbackAllowed, protocol_mode: None, request_auth_provider: None, request_hook: None, })");
        (Assert_eq, "catalog .servers() .map(|(_, server)| (server.config().environment_id.as_str(), server.source())) .collect::<Vec<_>>(), vec![ (\"a\", &selected_plugin_source(\"first\")), (\"b\", &selected_plugin_source(\"first\")) ]");
        (Assert_eq, "rebuilt.servers().count(), 1");
        (Assert_eq, "rebuilt.server(&key), catalog.server(&key)");
        (Assert_eq, "rebuilt.exposure().environment_id(&key), None");
        (Assert, "catalog.has_same_servers(&restored.build())");
        (Assert_eq, "resolved.servers().count(), 1");
        (Assert_eq, "resolved.server(&key).unwrap().source(), &if environment == \"a\" { selected_plugin_source(\"first\") } else { McpServerSource::Config },");
        (Assert_eq, "catalog.servers().count(), 1");
        (Assert_eq, "catalog .server(&McpServerKey::unscoped(\"docs\")) .unwrap() .config(), &config");
        (Assert_eq, "catalog.servers().count(), 0") ] }
  let disabled_selected_plugin_does_not_veto_runtime_overlays () : scenario =
    { name = "disabled_selected_plugin_does_not_veto_runtime_overlays"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "server"; "builder"; "register"; "from_selected_plugin"; "to_string"; "plugin"; "build"; "to_builder"; "from_extension"; "clone"; "unscoped"; "Some"; "extension_source" ];
      steps = [ (Assert_eq, "resolved.server(&McpServerKey::unscoped(\"docs\")), Some(&super::ResolvedMcpServer { key: McpServerKey::unscoped(\"docs\"), source: extension_source(\"hosted\"), config: extension, credential_policy: McpCredentialPolicy::HostFallbackAllowed, protocol_mode: None, request_auth_provider: None, request_hook: None, })") ] }
  let equal_precedence_uses_insertion_order_not_source_identity () : scenario =
    { name = "equal_precedence_uses_insertion_order_not_source_identity"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "builder"; "register"; "from_compatibility"; "to_string"; "server"; "build"; "unscoped"; "Some"; "compatibility_source"; "to_builder"; "remove_compatibility"; "conflicts"; "remove" ];
      steps = [ (Assert_eq, "catalog.server(&McpServerKey::unscoped(\"docs\")), Some(&super::ResolvedMcpServer { key: McpServerKey::unscoped(\"docs\"), source: compatibility_source(\"a-second\"), config: server(\"https://second.example/mcp\"), credential_policy: McpCredentialPolicy::HostFallbackAllowed, protocol_mode: None, request_auth_provider: None, request_hook: None, })");
        (Assert_eq, "catalog.server(&McpServerKey::unscoped(\"docs\")), None");
        (Assert_eq, "catalog.conflicts(), &[McpServerConflict { server_key: McpServerKey::unscoped(\"docs\"), outcome: remove(compatibility_source(\"remove-last\")), contenders: vec![ register(compatibility_source(\"z-first\")), register(compatibility_source(\"a-second\")), remove(compatibility_source(\"remove-last\")), ], }]") ] }
  let extension_protocol_mode_follows_the_winner_through_materialization () : scenario =
    { name = "extension_protocol_mode_follows_the_winner_through_materialization"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "server"; "builder"; "register"; "from_extension"; "to_string"; "clone"; "with_protocol_mode"; "build"; "unscoped"; "and_then"; "has_same_servers"; "with_materialized_servers"; "from"; "Some"; "extension_source" ];
      steps = [ (Assert_eq, "without_override .server(&McpServerKey::unscoped(\"apps\")) .and_then(ResolvedMcpServer::protocol_mode), None");
        (Assert, "!without_override.has_same_servers(&with_override)");
        (Assert_eq, "materialized.server(&McpServerKey::unscoped(\"apps\")), Some(&ResolvedMcpServer { key: McpServerKey::unscoped(\"apps\"), source: extension_source(\"winner\"), config: refreshed, credential_policy: McpCredentialPolicy::HostFallbackAllowed, protocol_mode: Some(McpProtocolMode::Legacy), request_auth_provider: None, request_hook: None, })") ] }
  let request_auth_provider_survives_materialization_for_the_same_transport () : scenario =
    { name = "request_auth_provider_survives_materialization_for_the_same_transport"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Ok"; "to_owned"; "owner_key"; "unscoped"; "server"; "new"; "builder"; "register"; "from_extension"; "with_request_auth_provider"; "clone"; "build"; "with_materialized_servers"; "configured_servers"; "and_then"; "Some"; "from"; "map" ];
      steps = [ (Assert_eq, "rebuilt.server(&key), catalog.server(&key)");
        (Assert_eq, "rebuilt .server(&key) .and_then(ResolvedMcpServer::request_auth_provider), Some(&provider)");
        (Assert_eq, "retargeted.server(&key).map(ResolvedMcpServer::config), Some(&McpServerConfig { enabled: false, ..changed_url })") ] }
  let environment_policy_exempts_only_explicitly_host_owned_apps () : scenario =
    { name = "environment_policy_exempts_only_explicitly_host_owned_apps"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Some"; "new"; "from_extension"; "to_string"; "server"; "from_hosted_apps"; "builder"; "register"; "from_config"; "clone"; "build_with_environment_authority"; "Restricted"; "to_builder"; "unscoped"; "expect"; "config"; "with_materialized_servers"; "configured_servers"; "build" ];
      steps = [ (Assert_eq, "catalog .server(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) .expect(\"Apps registration\") .config() .enabled, expected");
        (Expect, "Apps registration");
        (Assert_eq, "builder.build().configured_servers(), denied.configured_servers()") ] }
  let environment_policy_preserves_selected_plugin_and_empty_server_allowlist_semantics () : scenario =
    { name = "environment_policy_preserves_selected_plugin_and_empty_server_allowlist_semantics"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "builder"; "register"; "from_selected_plugin"; "to_string"; "plugin"; "server"; "Some"; "from"; "new"; "clone"; "build_with_environment_authority"; "Restricted"; "in_environment"; "expect"; "config" ];
      steps = [ (Assert_eq, "resolved .server(&McpServerKey::in_environment( DEFAULT_MCP_SERVER_ENVIRONMENT_ID, \"selected\" )) .expect(\"selected plugin\") .config() .enabled, expected");
        (Expect, "selected plugin") ] }
  let retired_plugin_ema_does_not_veto_a_later_runtime_registration () : scenario =
    { name = "retired_plugin_ema_does_not_veto_a_later_runtime_registration"; source = "codex-mcp/src/catalog_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "server"; "builder"; "register"; "from_plugin"; "to_string"; "plugin"; "build"; "in_environment"; "unwrap"; "config"; "to_builder"; "from_extension"; "clone"; "unscoped" ];
      steps = [ (Assert, "!catalog .server(&McpServerKey::in_environment( DEFAULT_MCP_SERVER_ENVIRONMENT_ID, \"docs\" )) .unwrap() .config() .enabled");
        (Assert_eq, "builder .build() .server(&McpServerKey::unscoped(\"docs\")) .unwrap() .config(), &expected") ] }
end

module CodexMcpSrcPluginConfigTests = struct
  let plugin_root_uri () : scenario =
    { name = "plugin_root_uri"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_host_native_path"; "expect" ];
      steps = [ (Expect, "plugin root URI") ] }
  let agent_plugin_placeholder_expansion_is_single_pass () : scenario =
    { name = "agent_plugin_placeholder_expansion_is_single_pass"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "join"; "parent"; "expect"; "parse_agent_plugin_mcp_config"; "display" ];
      steps = [ (Expect, "plugin root parent");
        (Expect, "parse Agent Plugins MCP config");
        (Panic, "\"expected stdio transport\"");
        (Assert_eq, "args, &vec![format!( \"{}:{}\", plugin_root.display(), plugin_data_root.display() )]") ] }
  let agent_plugin_mcp_expands_reserved_paths_and_maps_transports () : scenario =
    { name = "agent_plugin_mcp_expands_reserved_paths_and_maps_transports"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parent"; "expect"; "join"; "parse_agent_plugin_mcp_config"; "is_empty"; "get"; "display"; "as_ref"; "Some"; "to_string"; "from_path"; "and_then" ];
      steps = [ (Expect, "parent");
        (Expect, "parse Agent Plugins MCP config");
        (Assert, "outcome.errors.is_empty()");
        (Expect, "local server");
        (Panic, "\"expected stdio transport\"");
        (Assert_eq, "args, &vec![ format!(\"{}/server.py\", plugin_root.display()), format!(\"{}/state.json\", plugin_data_root.display()), ]");
        (Assert_eq, "env.as_ref().expect(\"environment\").get(\"PLUGIN_ROOT\"), Some(&plugin_root.display().to_string())");
        (Expect, "environment");
        (Assert_eq, "env.as_ref().expect(\"environment\").get(\"PLUGIN_DATA\"), Some(&plugin_data_root.display().to_string())");
        (Expect, "environment");
        (Assert_eq, "cwd.as_ref(), Some(&LegacyAppPathString::from_path( &plugin_root.join(\"scripts\") ))");
        (Expect, "remote server");
        (Panic, "\"expected HTTP transport\"");
        (Assert_eq, "http_headers .as_ref() .and_then(|headers| headers.get(\"X-Plugin\")), Some(&\"demo\".to_string())") ] }
  let agent_plugin_mcp_handles_portable_path_and_http_edge_cases () : scenario =
    { name = "agent_plugin_mcp_handles_portable_path_and_http_edge_cases"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parent"; "expect"; "join"; "parse_agent_plugin_mcp_config"; "is_empty"; "keys"; "display"; "to_string"; "as_ref"; "Some"; "from_path"; "as_path"; "from" ];
      steps = [ (Expect, "parent");
        (Expect, "parse Agent Plugins MCP config");
        (Assert, "outcome.errors.is_empty()");
        (Assert_eq, "outcome.servers.keys().collect::<Vec<_>>(), vec![ \"contained\", \"data-slash\", \"headers\", \"loopback\", \"redundant-separator\", \"root-slash\" ]");
        (Panic, "\"expected stdio transport\"");
        (Assert_eq, "command, &plugin_root.join(\"server\").display().to_string()");
        (Assert_eq, "cwd.as_ref(), Some(&LegacyAppPathString::from_path(&plugin_root.join(\"data\")))");
        (Panic, "\"expected stdio transport\"");
        (Assert_eq, "command, &plugin_root.join(\"bin\").join(\"server\").display().to_string()");
        (Panic, "\"expected stdio transport\"");
        (Assert_eq, "cwd.as_ref(), Some(&LegacyAppPathString::from_path(expected_cwd))");
        (Panic, "\"expected HTTP transport\"");
        (Assert_eq, "http_headers, &Some(HashMap::from([ (\"X-Plugin\".to_string(), \"demo\".to_string()), (\"X-Plugin-Name\".to_string(), \"café\".to_string()), ]))") ] }
  let agent_plugin_mcp_skips_invalid_server_without_disabling_siblings () : scenario =
    { name = "agent_plugin_mcp_skips_invalid_server_without_disabling_siblings"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_agent_plugin_mcp_config"; "join"; "expect"; "keys"; "len"; "contains" ];
      steps = [ (Expect, "parse Agent Plugins MCP config");
        (Assert_eq, "outcome.servers.keys().collect::<Vec<_>>(), vec![\"valid\"]");
        (Assert_eq, "outcome.errors.len(), 1");
        (Assert_eq, "outcome.errors[0].name, \"reserved\"");
        (Assert, "outcome.errors[0] .message .contains(\"reserved variable `PLUGIN_ROOT`\")") ] }
  let agent_plugin_mcp_preserves_server_named_mcp_servers () : scenario =
    { name = "agent_plugin_mcp_preserves_server_named_mcp_servers"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_agent_plugin_mcp_config"; "join"; "expect"; "is_empty"; "keys" ];
      steps = [ (Expect, "parse Agent Plugins MCP config");
        (Assert, "outcome.errors.is_empty()");
        (Assert_eq, "outcome.servers.keys().collect::<Vec<_>>(), vec![\"mcpServers\", \"sibling\"]") ] }
  let agent_plugin_mcp_preserves_arbitrary_server_names () : scenario =
    { name = "agent_plugin_mcp_preserves_arbitrary_server_names"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_agent_plugin_mcp_config"; "join"; "expect"; "is_empty"; "contains_key" ];
      steps = [ (Expect, "parse Agent Plugins MCP config");
        (Assert, "outcome.errors.is_empty()");
        (Assert, "outcome.servers.contains_key(\"agent.smoke / local\")") ] }
  let agent_plugin_mcp_rejects_explicit_null_optional_fields () : scenario =
    { name = "agent_plugin_mcp_rejects_explicit_null_optional_fields"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_agent_plugin_mcp_config"; "join"; "expect"; "is_empty"; "len"; "iter"; "any"; "contains" ];
      steps = [ (Expect, "parse Agent Plugins MCP config");
        (Assert, "outcome.servers.is_empty()");
        (Assert_eq, "outcome.errors.len(), 2");
        (Assert, "outcome .errors .iter() .any(|error| error.message.contains(\"`cwd`\"))");
        (Assert, "outcome .errors .iter() .any(|error| error.message.contains(\"`headers`\"))") ] }
  let agent_plugin_mcp_rejects_reserved_environment_aliases_case_insensitively () : scenario =
    { name = "agent_plugin_mcp_rejects_reserved_environment_aliases_case_insensitively"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_agent_plugin_mcp_config"; "join"; "expect"; "is_empty"; "len" ];
      steps = [ (Expect, "parse Agent Plugins MCP config");
        (Assert, "outcome.servers.is_empty()");
        (Assert_eq, "outcome.errors.len(), 1") ] }
  let agent_plugin_mcp_overlays_windows_environment_case_insensitively () : scenario =
    { name = "agent_plugin_mcp_overlays_windows_environment_case_insensitively"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_agent_plugin_mcp_config"; "join"; "expect"; "keys"; "len"; "as_ref"; "and_then"; "get"; "Some"; "to_string" ];
      steps = [ (Expect, "parse Agent Plugins MCP config");
        (Assert_eq, "outcome.servers.keys().collect::<Vec<_>>(), vec![\"configured\"]");
        (Assert_eq, "outcome.errors.len(), 1");
        (Panic, "\"expected stdio transport\"");
        (Assert_eq, "env.as_ref().and_then(|env| env.get(\"PATH\")), Some(&\"configured\".to_string())") ] }
  let agent_plugin_mcp_resolves_root_before_collapsing_parent_components () : scenario =
    { name = "agent_plugin_mcp_resolves_root_before_collapsing_parent_components"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "expect"; "path"; "join"; "create_dir_all"; "canonicalize"; "symlink"; "parse_agent_plugin_mcp_config"; "is_empty"; "as_ref"; "and_then"; "get"; "Some"; "display"; "to_string"; "from_path" ];
      steps = [ (Expect, "temporary directory");
        (Expect, "create base directory");
        (Expect, "create symlink target");
        (Expect, "create resolved plugin root");
        (Expect, "create plugin data root");
        (Expect, "canonical plugin root");
        (Expect, "create root symlink");
        (Expect, "parse Agent Plugins MCP config");
        (Assert, "outcome.errors.is_empty()");
        (Panic, "\"expected stdio transport\"");
        (Assert_eq, "env.as_ref().and_then(|env| env.get(\"PLUGIN_ROOT\")), Some(&canonical_plugin_root.display().to_string())");
        (Assert_eq, "cwd.as_ref(), Some(&LegacyAppPathString::from_path(&canonical_plugin_root))") ] }
  let agent_plugin_mcp_rejects_missing_descendant_below_escaping_symlink () : scenario =
    { name = "agent_plugin_mcp_rejects_missing_descendant_below_escaping_symlink"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "tempdir"; "expect"; "path"; "join"; "create_dir_all"; "symlink"; "parse_agent_plugin_mcp_config"; "is_empty"; "len"; "contains" ];
      steps = [ (Expect, "temporary directory");
        (Expect, "create plugin root");
        (Expect, "create plugin data root");
        (Expect, "create outside directory");
        (Expect, "create escaping symlink");
        (Expect, "parse Agent Plugins MCP config");
        (Assert, "outcome.servers.is_empty()");
        (Assert_eq, "outcome.errors.len(), 1");
        (Assert, "outcome.errors[0].message.contains(\"must remain within\")") ] }
  let agent_plugin_mcp_enforces_closed_transport_and_path_semantics () : scenario =
    { name = "agent_plugin_mcp_enforces_closed_transport_and_path_semantics"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_agent_plugin_mcp_config"; "join"; "expect"; "keys"; "len" ];
      steps = [ (Expect, "parse Agent Plugins MCP config");
        (Assert_eq, "outcome.servers.keys().collect::<Vec<_>>(), vec![\"valid\"]");
        (Assert_eq, "outcome.errors.len(), 8") ] }
  let agent_plugin_mcp_rejects_drive_relative_windows_command () : scenario =
    { name = "agent_plugin_mcp_rejects_drive_relative_windows_command"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_agent_plugin_mcp_config"; "join"; "expect"; "is_empty"; "len" ];
      steps = [ (Expect, "parse Agent Plugins MCP config");
        (Assert, "outcome.servers.is_empty()");
        (Assert_eq, "outcome.errors.len(), 1") ] }
  let agent_plugin_mcp_treats_args_and_env_as_opaque_after_expansion () : scenario =
    { name = "agent_plugin_mcp_treats_args_and_env_as_opaque_after_expansion"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "join"; "parse_agent_plugin_mcp_config"; "expect"; "is_empty"; "display"; "as_ref"; "and_then"; "get"; "Some" ];
      steps = [ (Expect, "parse Agent Plugins MCP config");
        (Assert, "outcome.errors.is_empty()");
        (Panic, "\"expected stdio transport\"");
        (Assert_eq, "args, &vec![format!(\"{}/../opaque\", plugin_root.display())]");
        (Assert_eq, "env.as_ref().and_then(|env| env.get(\"OPAQUE\")), Some(&format!(\"{}/../opaque\", data_root.display()))") ] }
  let agent_plugin_mcp_rejects_unsupported_schema () : scenario =
    { name = "agent_plugin_mcp_rejects_unsupported_schema"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_agent_plugin_mcp_config"; "join"; "expect_err"; "to_string"; "contains" ];
      steps = [ (Assert, "error .to_string() .contains(\"unsupported Agent Plugins MCP schema\")") ] }
  let stdio_server () : scenario =
    { name = "stdio_server"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "default"; "to_string"; "new"; "Some" ];
      steps = [] }
  let declared_placement_preserves_local_plugin_normalization () : scenario =
    { name = "declared_placement_preserves_local_plugin_normalization"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "stdio_server"; "from_path"; "join"; "new"; "default"; "to_string"; "Some"; "into"; "clone"; "parse_plugin_mcp_config"; "expect"; "from" ];
      steps = [ (Expect, "parse plugin MCP config");
        (Assert_eq, "outcome, PluginMcpConfigParseOutcome { servers: BTreeMap::from([ (\"demo\".to_string(), expected_stdio), (\"helper\".to_string(), expected_helper), (\"hosted\".to_string(), expected_http), ]), errors: Vec::new(), }") ] }
  let native_plugin_mcp_cannot_self_declare_ema_auth () : scenario =
    { name = "native_plugin_mcp_cannot_self_declare_ema_auth"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "parse_plugin_mcp_config"; "plugin_root"; "to_string"; "expect"; "new" ];
      steps = [ (Expect, "parse plugin MCP config");
        (Assert_eq, "outcome, PluginMcpConfigParseOutcome { servers: BTreeMap::new(), errors: vec![PluginMcpServerParseError { name: \"enterprise\".to_string(), message: \"plugin MCP declarations cannot select ema_auth; configure enterprise authentication in host policy\".to_string(), }], }") ] }
  let environment_placement_forces_authority_and_defaults_null_cwd () : scenario =
    { name = "environment_placement_forces_authority_and_defaults_null_cwd"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "plugin_root_uri"; "parse_executor_plugin_mcp_config"; "expect"; "from"; "to_string"; "stdio_server"; "into"; "Some"; "new" ];
      steps = [ (Expect, "parse plugin MCP config");
        (Assert_eq, "outcome, PluginMcpConfigParseOutcome { servers: BTreeMap::from([( \"demo\".to_string(), stdio_server( \"demo-mcp\", \"executor-1\", plugin_root_uri.into(), vec![ McpServerEnvVar::Config { name: \"EXECUTOR_TOKEN\".to_string(), source: Some(\"remote\".to_string()), }, McpServerEnvVar::Config { name: \"OTHER_TOKEN\".to_string(), source: Some(\"remote\".to_string()), }, ], ), )]), errors: Vec::new(), }") ] }
  let environment_placement_resolves_relative_cwd_beneath_plugin_root () : scenario =
    { name = "environment_placement_resolves_relative_cwd_beneath_plugin_root"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "plugin_root_uri"; "parse_executor_plugin_mcp_config"; "expect"; "from"; "to_string"; "stdio_server"; "join"; "into"; "new" ];
      steps = [ (Expect, "parse plugin MCP config");
        (Assert_eq, "outcome, PluginMcpConfigParseOutcome { servers: BTreeMap::from([( \"demo\".to_string(), stdio_server( \"demo-mcp\", \"executor-1\", plugin_root_uri .join(\"scripts\") .expect(\"plugin cwd URI\") .into(), Vec::new(), ), )]), errors: Vec::new(), }");
        (Expect, "plugin cwd URI") ] }
  let executor_environment_placement_resolves_foreign_uri_cwd () : scenario =
    { name = "executor_environment_placement_resolves_foreign_uri_cwd"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "parse"; "expect"; "parse_executor_plugin_mcp_config"; "normalize_executor_plugin_mcp_declarations"; "from"; "to_string"; "json"; "stdio_server"; "join"; "new" ];
      steps = [ (Expect, "plugin root URI");
        (Expect, "parse plugin MCP config");
        (Assert_eq, "normalize_executor_plugin_mcp_declarations( &plugin_root, BTreeMap::from([( \"demo\".to_string(), serde_json::json!({\"command\": \"demo-mcp\", \"cwd\": \"scripts\"}), )]), \"executor-1\", ), outcome");
        (Assert_eq, "outcome, PluginMcpConfigParseOutcome { servers: BTreeMap::from([( \"demo\".to_string(), stdio_server( \"demo-mcp\", \"executor-1\", LegacyAppPathString::from( plugin_root.join(\"scripts\").expect(\"executor cwd URI\"), ), Vec::new(), ), )]), errors: Vec::new(), }");
        (Expect, "executor cwd URI") ] }
  let environment_placement_rejects_relative_cwd_that_escapes_package () : scenario =
    { name = "environment_placement_rejects_relative_cwd_that_escapes_package"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "plugin_root_uri"; "parse_executor_plugin_mcp_config"; "expect"; "new"; "to_string" ];
      steps = [ (Expect, "parse plugin MCP config");
        (Assert_eq, "outcome, PluginMcpConfigParseOutcome { servers: BTreeMap::new(), errors: vec![PluginMcpServerParseError { name: \"demo\".to_string(), message: format!( \"cwd `../outside` must remain within plugin root `{plugin_root_uri}`\" ), }], }") ] }
  let environment_placement_rejects_orchestrator_env_vars () : scenario =
    { name = "environment_placement_rejects_orchestrator_env_vars"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_executor_plugin_mcp_config"; "plugin_root_uri"; "expect"; "new"; "to_string" ];
      steps = [ (Expect, "parse plugin MCP config");
        (Assert_eq, "outcome, PluginMcpConfigParseOutcome { servers: BTreeMap::new(), errors: vec![PluginMcpServerParseError { name: \"demo\".to_string(), message: \"env_vars entry `TOKEN` cannot use source `local` in an executor-owned plugin\" .to_string(), }], }") ] }
  let remote_environment_placement_preserves_bearer_and_rejects_header_env_references () : scenario =
    { name = "remote_environment_placement_preserves_bearer_and_rejects_header_env_references"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_executor_plugin_mcp_config"; "plugin_root_uri"; "expect"; "from"; "to_string"; "from_value"; "json" ];
      steps = [ (Expect, "parse plugin MCP config");
        (Assert_eq, "outcome, PluginMcpConfigParseOutcome { servers: BTreeMap::from([( \"bearer\".to_string(), serde_json::from_value(serde_json::json!({ \"url\": \"https://example.com/bearer\", \"bearer_token_env_var\": \"TOKEN\", \"environment_id\": \"executor-1\", })) .expect(\"executor-owned bearer configuration\"), )]), errors: vec![PluginMcpServerParseError { name: \"headers\".to_string(), message: \"`env_http_headers` requires executor-side environment resolution for an executor-owned HTTP MCP\" .to_string(), }], }");
        (Expect, "executor-owned bearer configuration") ] }
  let local_environment_placement_preserves_http_env_references () : scenario =
    { name = "local_environment_placement_preserves_http_env_references"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_executor_plugin_mcp_config"; "plugin_root_uri"; "expect"; "from"; "to_string"; "default"; "Some"; "new" ];
      steps = [ (Expect, "parse plugin MCP config");
        (Assert_eq, "outcome, PluginMcpConfigParseOutcome { servers: BTreeMap::from([( \"demo\".to_string(), McpServerConfig { auth: Default::default(), transport: McpServerTransportConfig::StreamableHttp { url: \"https://example.com/mcp\".to_string(), bearer_token_env_var: Some(\"TOKEN\".to_string()), http_headers: None, env_http_headers: Some(HashMap::from([( \"X-Account\".to_string(), \"ACCOUNT_ID\".to_string(), )])), http_headers_helper: None, http_headers_helper_env_vars: None, }, environment_id: DEFAULT_MCP_SERVER_ENVIRONMENT_ID.to_string(), enabled: true, required: false, startup_readiness: Default::default(), supports_parallel_tool_calls: false, tool_input_schema_max_bytes: None, omit_tools_from: None, disabled_reason: None, upstream_url: None, startup_timeout_sec: None, tool_timeout_sec: None, default_tools_approval_mode: None, enabled_tools: None, disabled_tools: None, scopes: None, oauth: None, oauth_resource: None, tools: HashMap::new(), }, )]), errors: Vec::new(), }") ] }
  let local_environment_placement_preserves_local_env_vars () : scenario =
    { name = "local_environment_placement_preserves_local_env_vars"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "plugin_root_uri"; "parse_executor_plugin_mcp_config"; "expect"; "from"; "to_string"; "stdio_server"; "into"; "Name"; "Some"; "new" ];
      steps = [ (Expect, "parse plugin MCP config");
        (Assert_eq, "outcome, PluginMcpConfigParseOutcome { servers: BTreeMap::from([( \"demo\".to_string(), stdio_server( \"demo-mcp\", DEFAULT_MCP_SERVER_ENVIRONMENT_ID, plugin_root_uri.into(), vec![ McpServerEnvVar::Name(\"TOKEN\".to_string()), McpServerEnvVar::Config { name: \"OTHER\".to_string(), source: Some(\"local\".to_string()), }, ], ), )]), errors: Vec::new(), }") ] }
  let local_environment_placement_rejects_remote_env_vars () : scenario =
    { name = "local_environment_placement_rejects_remote_env_vars"; source = "codex-mcp/src/plugin_config_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "plugin_root"; "parse_executor_plugin_mcp_config"; "plugin_root_uri"; "expect"; "new"; "to_string" ];
      steps = [ (Expect, "parse plugin MCP config");
        (Assert_eq, "outcome, PluginMcpConfigParseOutcome { servers: BTreeMap::new(), errors: vec![PluginMcpServerParseError { name: \"demo\".to_string(), message: \"env_vars entry `TOKEN` cannot use source `remote` in a local environment\" .to_string(), }], }") ] }
end

module CodexMcpSrcBindingTests = struct
  let test_step () : scenario =
    { name = "test_step"; source = "codex-mcp/src/binding_tests.rs";
      is_test = false; is_async = true; should_panic = false;
      calls = [ "unscoped"; "to_string"; "new"; "default"; "new_in_process_client"; "expect"; "clone"; "Some"; "from"; "empty"; "test_mcp_config"; "temp_dir"; "to_builder"; "register"; "from_config"; "from_value"; "json"; "build"; "join"; "insert" ];
      steps = [ (Expect, "create in-process MCP client");
        (Expect, "test server config") ] }
  let prepared_call_keeps_captured_connection_and_authority_after_refresh () : scenario =
    { name = "prepared_call_keeps_captured_connection_and_authority_after_refresh"; source = "codex-mcp/src/binding_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_step"; "prepare_call"; "unscoped"; "expect"; "downgrade"; "tools"; "as_deref"; "tool_info"; "server_origin"; "server_environment_id"; "server_pollutes_memory"; "tool_approval_mode"; "plugin_id"; "is_selected_plugin_server"; "server_supports_sandbox_state_meta_capability"; "Some"; "ptr_eq"; "permission_source"; "bail"; "current_dir" ];
      steps = [ (Expect, "old step should prepare the advertised tool");
        (Expect, "new step should prepare the advertised tool");
        (Assert_eq, "( old.step.tools()[0].tool.description.as_deref(), old_call.tool_info().tool.description.as_deref(), old_call.server_origin(), old_call.server_environment_id(), old_call.server_pollutes_memory(), old_call.tool_approval_mode(), old_call.plugin_id(), old_call.is_selected_plugin_server(), old_call .server_supports_sandbox_state_meta_capability() .await?, ), ( Some(\"old catalog\"), Some(\"old catalog\"), Some(\"https://old.example\"), \"old-environment\", true, AppToolApproval::Prompt, Some(\"old-plugin\"), true, true, )");
        (Assert_eq, "( new.step.tools()[0].tool.description.as_deref(), new_call.tool_info().tool.description.as_deref(), new_call.server_environment_id(), new_call.tool_approval_mode(), ), ( Some(\"new catalog\"), Some(\"new catalog\"), \"new-environment\", AppToolApproval::Approve, )");
        (Assert, "Arc::ptr_eq(&old_call.client.client, &old.client)");
        (Assert, "!Arc::ptr_eq(&old.client, &new.client)");
        (Assert_eq, "( &sandbox.cwd, &sandbox.user_home_dir, &sandbox.temporary_directories ), ( &PathUri::from_abs_path(&old_root.join(\"executor\")), &Some(PathUri::from_abs_path(&old_root.join(\"home\"))), &Some(vec![PathUri::from_abs_path(&old_root.join(\"tmp\"))]), ),");
        (Assert_eq, "host_cwd, &AbsolutePathBuf::current_dir()?.join(\"new\")");
        (Assert_eq, "( old_call.config().approval_policy.value(), old_call.permission_profile(), old_call.config().approvals_reviewer, old_call.config().environment_use_mxc.get(\"old-environment\"), ), ( AskForApproval::Never, &PermissionProfile::read_only(), ApprovalsReviewer::User, Some(&false), )");
        (Assert_eq, "( new_call.config().approval_policy.value(), new_call.config().approvals_reviewer, new_call.config().environment_use_mxc.get(\"new-environment\"), ), ( AskForApproval::OnRequest, ApprovalsReviewer::AutoReview, Some(&true) )");
        (Assert, "old_connections.upgrade().is_some(), \"the prepared call should keep its captured connection set alive\"");
        (Assert, "old_connections.upgrade().is_none(), \"the captured connection set should be released with the prepared call\"") ] }
  let prepared_call_does_not_reroute_after_captured_connection_closes () : scenario =
    { name = "prepared_call_does_not_reroute_after_captured_connection_closes"; source = "codex-mcp/src/binding_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_step"; "prepare_call"; "unscoped"; "expect"; "ptr_eq"; "shutdown"; "call"; "Some"; "json"; "expect_err"; "contains" ];
      steps = [ (Expect, "old step should prepare the advertised tool");
        (Assert, "!Arc::ptr_eq(&old.client, &new.client)");
        (Assert, "format!(\"{error:#}\").contains(\"MCP client is shut down\"), \"the prepared call should fail on its captured client: {error:#}\"") ] }
  let prepared_call_is_rejected_after_catalog_refresh () : scenario =
    { name = "prepared_call_is_rejected_after_catalog_refresh"; source = "codex-mcp/src/binding_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_step"; "prepare_call"; "unscoped"; "expect"; "refresh"; "Ok"; "tools"; "to_vec"; "Some"; "call"; "json"; "expect_err"; "contains" ];
      steps = [ (Expect, "step should prepare the advertised tool");
        (Expect, "refresh tool catalog");
        (Assert, "format!(\"{error:#}\").contains(\"catalog changed\"), \"unexpected error: {error:#}\"") ] }
  let stale_prepared_call_does_not_run_preparation_or_admission () : scenario =
    { name = "stale_prepared_call_does_not_run_preparation_or_admission"; source = "codex-mcp/src/binding_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_step"; "prepare_call"; "unscoped"; "expect"; "refresh"; "Ok"; "tools"; "to_vec"; "Some"; "new"; "clone"; "call_with_admission"; "store"; "expect_err"; "load" ];
      steps = [ (Expect, "step should prepare the advertised tool");
        (Expect, "refresh tool catalog");
        (Assert, "!prepared_side_effect_ran.load(Ordering::SeqCst)");
        (Assert, "!execution_started.load(Ordering::SeqCst)") ] }
  let preparation_holds_catalog_authority_until_it_finishes () : scenario =
    { name = "preparation_holds_catalog_authority_until_it_finishes"; source = "codex-mcp/src/binding_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_step"; "prepare_call"; "unscoped"; "expect"; "new"; "clone"; "spawn"; "call_with_preparation"; "notify_one"; "notified"; "Err"; "anyhow"; "refresh"; "Ok"; "tools"; "to_vec"; "store"; "Some"; "pin"; "poll" ];
      steps = [ (Expect, "step should prepare the advertised tool");
        (Assert, "futures::poll!(&mut refresh).is_pending(), \"catalog replacement must wait for irreversible call preparation\"");
        (Assert, "!validation_reached.load(Ordering::SeqCst), \"publication validation must not hold its guard while calls drain\"");
        (Expect, "call task should finish");
        (Expect, "catalog refresh should finish after preparation");
        (Assert, "validation_reached.load(Ordering::SeqCst)") ] }
  let sandbox_executable_requires_local_stdio_and_a_full_cli () : scenario =
    { name = "sandbox_executable_requires_local_stdio_and_a_full_cli"; source = "codex-mcp/src/binding_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "test_step"; "prepare_call"; "unscoped"; "expect"; "cargo_bin"; "json"; "Some"; "clone"; "from_absolute_path_checked"; "current_exe"; "from_bytes"; "into"; "make_mut"; "builder"; "register"; "from_config"; "to_owned"; "from_value"; "build"; "sandbox_codex_executable" ];
      steps = [ (Expect, "prepared call");
        (Assert_eq, "call.sandbox_codex_executable().await, expected");
        (Assert_eq, "metadata, Some(expected_metadata)") ] }
end

module CodexMcpSrcClientCapabilitiesTests = struct
  let selects_only_supported_mcp_extensions () : scenario =
    { name = "selects_only_supported_mcp_extensions"; source = "codex-mcp/src/client_capabilities_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "from"; "to_string"; "clone"; "client_mcp_extensions"; "Some"; "new" ];
      steps = [ (Assert_eq, "client_mcp_extensions( Some(&extensions), false, ), ClientMcpExtensions::new(HashMap::from([ ( OPENAI_ELICITATION_EXTENSION_ID.to_string(), json!({\"form\": form}), ), (MCP_APP_UI_EXTENSION_ID.to_string(), app_ui), (OPENAI_FORM_EXTENSION_ID.to_string(), json!({})), ( OPENAI_STANDARD_FORM_INPUT_EXTENSION_ID.to_string(), json!({}), ), ]))") ] }
  let normalizes_legacy_form_capability_into_extensions () : scenario =
    { name = "normalizes_legacy_form_capability_into_extensions"; source = "codex-mcp/src/client_capabilities_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "client_mcp_extensions"; "new"; "from"; "to_string"; "json" ];
      steps = [ (Assert_eq, "client_mcp_extensions( None, true, ), ClientMcpExtensions::new(HashMap::from([( OPENAI_FORM_EXTENSION_ID.to_string(), json!({}), )]))") ] }
  let user_verification_is_projected_only_to_the_host_owned_plugin_service () : scenario =
    { name = "user_verification_is_projected_only_to_the_host_owned_plugin_service"; source = "codex-mcp/src/client_capabilities_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "codex_apps_mcp_server_config"; "new"; "to_string"; "json"; "server_mcp_extensions"; "from_hosted_apps"; "clone"; "with_protocol_mode"; "from_extension"; "into"; "from_config"; "builder"; "register"; "build"; "server"; "unscoped" ];
      steps = [ (Assert_eq, "server_mcp_extensions( &extensions, CODEX_APPS_MCP_SERVER_NAME, None, true, \"https://chatgpt.com\", ), ClientMcpExtensions::new([( OPENAI_ELICITATION_EXTENSION_ID.to_string(), json!({\"form\": {}}), )]),");
        (Assert_eq, "server_mcp_extensions( &extensions, name, catalog.server(&McpServerKey::unscoped(name)), false, \"https://chatgpt.com\", ), ClientMcpExtensions::new([(OPENAI_ELICITATION_EXTENSION_ID.to_string(), settings)]),") ] }
end

module CodexMcpSrcClientToolCatalogTests = struct
  let live_calls_release_catalog_state_and_cancellation_unblocks_refresh () : scenario =
    { name = "live_calls_release_catalog_state_and_cancellation_unblocks_refresh"; source = "codex-mcp/src/client_tool_catalog_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "channel"; "new"; "Some"; "read"; "pin"; "refresh"; "poll"; "is_pending"; "run_with_snapshot"; "try_write"; "is_ok"; "set"; "Ok"; "get"; "drop"; "now_or_never" ];
      steps = [ (Assert, "futures::poll!(&mut fetching).is_pending()");
        (Assert, "futures::poll!(&mut call).is_pending()");
        (Assert, "catalog.current.try_write().is_ok(), \"a live call must release catalog state\"");
        (Assert, "futures::poll!(&mut refresh).is_pending()");
        (Assert, "!fetched.get(), \"refreshes must fetch serially\"");
        (Assert, "futures::poll!(&mut refresh).is_pending()");
        (Assert, "fetched.get(), \"fetch can finish while a call is running\"");
        (Assert_matches, "refresh.now_or_never(), Some(Ok(Some(())))") ] }
  let accepted_task_does_not_block_refresh_or_new_calls () : scenario =
    { name = "accepted_task_does_not_block_refresh_or_new_calls"; source = "codex-mcp/src/client_tool_catalog_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "read"; "run_with_snapshot"; "notified"; "drop"; "pin"; "poll"; "is_pending"; "refresh"; "Ok"; "Some"; "notify_one"; "now_or_never" ];
      steps = [ (Assert, "futures::poll!(&mut task).is_pending()");
        (Assert, "futures::poll!(&mut refresh).is_pending()");
        (Assert, "futures::poll!(&mut task).is_pending()");
        (Assert_matches, "refresh.now_or_never(), Some(Ok(Some(())))");
        (Assert_matches, "call.now_or_never(), Some(Some(()))") ] }
  let nested_call_can_run_after_an_equivalent_broadcast () : scenario =
    { name = "nested_call_can_run_after_an_equivalent_broadcast"; source = "codex-mcp/src/client_tool_catalog_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "channel"; "new"; "Some"; "read"; "run_with_snapshot"; "send_replace"; "expect"; "now_or_never" ];
      steps = [ (Expect, "current tools must be usable");
        (Assert_matches, "outer.now_or_never(), Some(Some(()))") ] }
end

module CodexMcpSrcCodexAppsFileParamsTests = struct
  let declared_openai_file_fields_treat_names_literally () : scenario =
    { name = "declared_openai_file_fields_treat_names_literally"; source = "codex-mcp/src/codex_apps/file_params_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "as_object"; "expect"; "declared_openai_file_input_param_names"; "Some"; "to_string" ];
      steps = [ (Expect, "meta object");
        (Assert_eq, "declared_openai_file_input_param_names(Some(meta)), vec![ \"file\".to_string(), \"input_file\".to_string(), \"attachments\".to_string(), ]") ] }
  let prepare_openai_file_params_for_model_masks_file_params () : scenario =
    { name = "prepare_openai_file_params_for_model_masks_file_params"; source = "codex-mcp/src/codex_apps/file_params_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "test_tool"; "new"; "json"; "as_object"; "expect"; "clone"; "Some"; "MetaObject"; "tool_info"; "prepare_openai_file_params_for_model" ];
      steps = [ (Expect, "object");
        (Expect, "object");
        (Assert_eq, "*tool_info.tool.input_schema, serde_json::json!({ \"type\": \"object\", \"properties\": { \"file\": { \"type\": \"string\", \"description\": \"Original file payload. This parameter expects an absolute local file path. If you want to upload a file, provide the absolute path to that file here.\" }, \"files\": { \"type\": \"array\", \"items\": {\"type\": \"string\"}, \"description\": \"This parameter expects an absolute local file path. If you want to upload a file, provide the absolute path to that file here.\" } } }) .as_object() .expect(\"object\") .clone()");
        (Expect, "object") ] }
  let prepare_openai_file_params_for_model_derives_supported_optional_fields () : scenario =
    { name = "prepare_openai_file_params_for_model_derives_supported_optional_fields"; source = "codex-mcp/src/codex_apps/file_params_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "to_string"; "json"; "as_object"; "expect"; "clone"; "Some"; "MetaObject"; "tool_info"; "prepare_openai_file_params_for_model"; "from" ];
      steps = [ (Expect, "object");
        (Expect, "object");
        (Assert_eq, "tool_info.openai_file_input_optional_fields, HashMap::from([ (\"photoshop_image\".to_string(), Vec::new()), ( \"drive_import\".to_string(), vec![\"mime_type\".to_string(), \"file_name\".to_string()] ), ( \"attachments\".to_string(), vec![\"mime_type\".to_string(), \"file_name\".to_string()] ), (\"referenced_file\".to_string(), vec![\"file_name\".to_string()]), (\"custom_file\".to_string(), vec![\"mime_type\".to_string()]), ( \"open_file\".to_string(), vec![\"mime_type\".to_string(), \"file_name\".to_string()] ), ( \"explicitly_open_file\".to_string(), vec![\"mime_type\".to_string(), \"file_name\".to_string()] ), ( \"items_only_files\".to_string(), vec![\"file_name\".to_string()] ), (\"missing_file\".to_string(), Vec::new()), ])") ] }
  let prepare_openai_file_params_for_model_leaves_tools_without_file_params_unchanged () : scenario =
    { name = "prepare_openai_file_params_for_model_leaves_tools_without_file_params_unchanged"; source = "codex-mcp/src/codex_apps/file_params_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "test_tool"; "tool_info"; "clone"; "prepare_openai_file_params_for_model"; "is_empty" ];
      steps = [ (Assert_eq, "tool_info.tool, original_tool");
        (Assert, "tool_info.openai_file_input_optional_fields.is_empty()") ] }
end

module CodexMcpSrcServerTests = struct
  let remote_http_connections_track_host_headers_but_not_executor_bearer_tokens () : scenario =
    { name = "remote_http_connections_track_host_headers_but_not_executor_bearer_tokens"; source = "codex-mcp/src/server_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_value"; "json"; "expect"; "referenced_environment_variables"; "to_string"; "var_os" ];
      steps = [ (Expect, "remote MCP configuration should deserialize");
        (Assert_eq, "referenced_environment_variables(&config), vec![(\"PATH\".to_string(), std::env::var_os(\"PATH\"))],");
        (Expect, "host-resolved remote MCP configuration should deserialize");
        (Assert_eq, "referenced_environment_variables(&remote_host_bearer), vec![(\"PATH\".to_string(), std::env::var_os(\"PATH\"))],");
        (Assert_eq, "referenced_environment_variables(&config), vec![ ( \"NODE_REPL_AUTH_TOKEN\".to_string(), std::env::var_os(\"NODE_REPL_AUTH_TOKEN\"), ), (\"PATH\".to_string(), std::env::var_os(\"PATH\")), ],") ] }
  let explicit_authorization_server () : scenario =
    { name = "explicit_authorization_server"; source = "codex-mcp/src/server_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_host_config"; "from_value"; "json"; "expect" ];
      steps = [ (Expect, "remote MCP configuration should deserialize") ] }
  let connection_identity_does_not_reuse_connections_across_credential_policies () : scenario =
    { name = "connection_identity_does_not_reuse_connections_across_credential_policies"; source = "codex-mcp/src/server_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "runtime_context"; "explicit_authorization_server"; "from_config_with_policy"; "config"; "clone"; "connection_identity"; "has_same_connection_config" ];
      steps = [ (Assert, "host_identity .has_same_connection_config(&connection_identity(&host_server, &runtime_context,))");
        (Assert, "executor_identity .has_same_connection_config(&connection_identity(&executor_server, &runtime_context,))");
        (Assert, "!host_identity.has_same_connection_config(&executor_identity)");
        (Assert, "!executor_identity.has_same_connection_config(&host_identity)") ] }
  let connection_identity_tracks_the_request_auth_provider () : scenario =
    { name = "connection_identity_tracks_the_request_auth_provider"; source = "codex-mcp/src/server_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "Ok"; "to_owned"; "owner_key"; "runtime_context"; "from_value"; "json"; "from_host_config"; "new"; "clone"; "with_request_auth_provider"; "Some"; "connection_identity" ];
      steps = [ (Assert, "identity == connection_identity(&same_provider, &context)");
        (Assert, "identity != connection_identity(&different_provider, &context)");
        (Assert, "identity != connection_identity(&server, &context)") ] }
  let executor_connection_identity_does_not_capture_host_environment_values () : scenario =
    { name = "executor_connection_identity_does_not_capture_host_environment_values"; source = "codex-mcp/src/server_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "runtime_context"; "from_host_config"; "from_value"; "json"; "expect"; "from_config_with_policy"; "config"; "clone"; "connection_identity"; "to_string"; "var_os"; "new" ];
      steps = [ (Expect, "remote MCP configuration should deserialize");
        (Assert_eq, "connection_identity(&host_server, &runtime_context).referenced_environment_variables, vec![(\"PATH\".to_string(), std::env::var_os(\"PATH\"))],");
        (Assert_eq, "connection_identity(&executor_server, &runtime_context).referenced_environment_variables, Vec::new(),") ] }
  let http_tool_catalog_cache_isolates_credential_policies_and_upstreams () : scenario =
    { name = "http_tool_catalog_cache_isolates_credential_policies_and_upstreams"; source = "codex-mcp/src/server_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "runtime_context"; "explicit_authorization_server"; "from_config_with_policy"; "config"; "clone"; "default"; "connection_identity"; "context"; "Some"; "expect"; "into"; "current_tools"; "publish_if_newest"; "begin_fetch"; "new" ];
      steps = [ (Expect, "explicit authorization permits catalog caching");
        (Assert_eq, "catalog.current_tools(), None");
        (Assert_eq, "context(&server).current_tools(), Some(Vec::new())") ] }
end

module CodexMcpSrcTrustedAccessTests = struct
  let header_auth () : scenario =
    { name = "header_auth"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "Headers"; "new"; "parse"; "unwrap"; "into_iter"; "collect" ];
      steps = [] }
  let fedramp_chatgpt_auth () : scenario =
    { name = "fedramp_chatgpt_auth"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "from_external_chatgpt_tokens"; "expect" ];
      steps = [ (Expect, "FedRAMP test auth") ] }
  let cyber_response () : scenario =
    { name = "cyber_response"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json" ];
      steps = [] }
  let expected_metadata () : scenario =
    { name = "expected_metadata"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = false; is_async = false; should_panic = false;
      calls = [ "json" ];
      steps = [] }
  let delivers_account_bound_verified_access_to_the_calling_plugin () : scenario =
    { name = "delivers_account_bound_verified_access_to_the_calling_plugin"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "cyber_response"; "json"; "context"; "create_dummy_chatgpt_auth_for_testing"; "clone"; "push"; "add_context"; "Some"; "expected_metadata"; "lock"; "expect"; "iter_mut"; "sort_by"; "cmp"; "to_string" ];
      steps = [ (Assert_eq, "metadata, Some(expected)");
        (Expect, "inspect recorded requests");
        (Assert_eq, "*requests, vec![HttpRequestParams { method: \"GET\".to_string(), url: \"https://chatgpt.com/backend-api/accounts/verified_access\".to_string(), headers: vec![ HttpHeader { name: \"authorization\".to_string(), value: \"Bearer Access Token\".to_string(), value_env_var: None, }, HttpHeader { name: \"chatgpt-account-id\".to_string(), value: \"account_id\".to_string(), value_env_var: None, }, ], body: None, timeout_ms: Some(2_500), redirect_policy: HttpRedirectPolicy::Stop, request_id: \"trusted-access-status\".to_string(), stream_response: true, }]") ] }
  let rejects_auth_without_a_nonempty_account_id () : scenario =
    { name = "rejects_auth_without_a_nonempty_account_id"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "Some"; "tempdir"; "path"; "join"; "to_vec"; "json"; "from_auth_storage"; "default"; "transport_default_auth_route_config"; "expect"; "new"; "cyber_response"; "context"; "clone"; "add_context"; "expected_metadata"; "lock"; "is_empty"; "Ok" ];
      steps = [ (Expect, "managed ChatGPT auth");
        (Assert_eq, "context(auth, client.clone()) .add_context( None) .await, Some(expected_metadata(\"unknown\", json!([]))), \"account_id={account_id:?}\"");
        (Assert, "client.requests.lock().expect(\"inspect requests\").is_empty()");
        (Expect, "inspect requests") ] }
  let rejects_api_key_authentication_without_sending_credentials () : scenario =
    { name = "rejects_api_key_authentication_without_sending_credentials"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "json"; "context"; "from_api_key"; "clone"; "add_context"; "Some"; "expected_metadata"; "lock"; "expect"; "is_empty" ];
      steps = [ (Assert_eq, "metadata, Some(expected)");
        (Assert, "client.requests.lock().expect(\"inspect requests\").is_empty()");
        (Expect, "inspect requests") ] }
  let rejects_initial_unsupported_auth_after_switch_to_chatgpt () : scenario =
    { name = "rejects_initial_unsupported_auth_after_switch_to_chatgpt"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "cyber_response"; "json"; "context"; "header_auth"; "clone"; "from_auth_for_testing"; "chatgpt_auth"; "add_context"; "Some"; "expected_metadata"; "lock"; "expect"; "is_empty" ];
      steps = [ (Assert_eq, "context.add_context( None).await, Some(expected_metadata(\"unknown\", json!([])))");
        (Assert, "client.requests.lock().expect(\"inspect requests\").is_empty()");
        (Expect, "inspect requests") ] }
  let maps_verified_access_states_and_rejects_invalid_provider_responses () : scenario =
    { name = "maps_verified_access_states_and_rejects_invalid_provider_responses"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "expected_metadata"; "cyber_response"; "to_string"; "context"; "create_dummy_chatgpt_auth_for_testing"; "new"; "add_context"; "expect" ];
      steps = [ (Expect, "metadata");
        (Assert_eq, "metadata, expected, \"HTTP {response_status}: {response_description}\"") ] }
  let replaces_untrusted_entitlements_on_malformed_response () : scenario =
    { name = "replaces_untrusted_entitlements_on_malformed_response"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "to_vec"; "context"; "chatgpt_auth"; "expected_metadata"; "json"; "add_context"; "Some" ];
      steps = [ (Assert_eq, "context .add_context(Some(json!({ \"threadId\": \"thread-1\", \"openai/entitlementContext\": { \"forged\": true } }))) .await, Some(expected)") ] }
  let rejects_verified_access_response_larger_than_one_mebibyte () : scenario =
    { name = "rejects_verified_access_response_larger_than_one_mebibyte"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "to_vec"; "cyber_response"; "json"; "expect"; "new"; "Some"; "as_ref"; "context"; "chatgpt_auth"; "add_context"; "expected_metadata" ];
      steps = [ (Expect, "serialize response");
        (Expect, "response chunks");
        (Assert_eq, "context(chatgpt_auth(\"account-a\"), Arc::new(client)) .add_context( None) .await, Some(expected_metadata(\"unknown\", json!([])))") ] }
  let returns_unknown_at_the_lookup_deadline () : scenario =
    { name = "returns_unknown_at_the_lookup_deadline"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "Some"; "context"; "chatgpt_auth"; "clone"; "add_context"; "pin"; "poll"; "as_mut"; "is_pending"; "lock"; "expect"; "len"; "advance"; "from_millis"; "now_or_never"; "expected_metadata"; "json" ];
      steps = [ (Assert, "futures::poll!(lookup.as_mut()).is_pending()");
        (Assert_eq, "client.requests.lock().expect(\"recorded requests\").len(), 1");
        (Expect, "recorded requests");
        (Assert, "futures::poll!(lookup.as_mut()).is_pending()");
        (Assert_eq, "lookup .now_or_never() .expect(\"lookup must finish at the deadline\"), Some(expected_metadata(\"unknown\", json!([])))");
        (Expect, "lookup must finish at the deadline") ] }
  let rejects_duplicate_cyber_programs () : scenario =
    { name = "rejects_duplicate_cyber_programs"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "json"; "clone"; "context"; "create_dummy_chatgpt_auth_for_testing"; "new"; "add_context"; "Some"; "expected_metadata" ];
      steps = [ (Assert_eq, "context.add_context( None).await, Some(expected_metadata(\"unknown\", json!([]))), \"duplicate programs: {programs}\"") ] }
  let rejects_identity_changes_before_sending_credentials () : scenario =
    { name = "rejects_identity_changes_before_sending_credentials"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "chatgpt_auth"; "fedramp_chatgpt_auth"; "new"; "cyber_response"; "json"; "context"; "clone"; "from_auth_for_testing"; "add_context"; "Some"; "expected_metadata"; "lock"; "expect"; "is_empty" ];
      steps = [ (Assert_eq, "context.add_context( None).await, Some(expected_metadata(\"unknown\", json!([]))), \"identity change before the request: {description}\"");
        (Assert, "client.requests.lock().expect(\"inspect requests\").is_empty(), \"identity change before the request: {description}\"");
        (Expect, "inspect requests") ] }
  let uses_the_checked_auth_snapshot_for_request_headers () : scenario =
    { name = "uses_the_checked_auth_snapshot_for_request_headers"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "cyber_response"; "json"; "context"; "chatgpt_auth"; "clone"; "from_external_chatgpt_tokens"; "set_external_auth"; "SequencedExternalAuth"; "from"; "header_auth"; "add_context"; "Some"; "expected_metadata"; "lock"; "expect"; "len"; "iter"; "find"; "to_string" ];
      steps = [ (Assert_eq, "context.add_context( None).await, Some(expected_metadata(\"not_granted\", json!([])))");
        (Expect, "recorded requests");
        (Assert_eq, "requests.len(), 1");
        (Assert_eq, "authorization, Some(&HttpHeader { name: \"authorization\".to_string(), value: \"Bearer header.e30.refreshed\".to_string(), value_env_var: None, })") ] }
  let rejects_identity_changes_while_request_is_in_flight () : scenario =
    { name = "rejects_identity_changes_while_request_is_in_flight"; source = "codex-mcp/src/trusted_access_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "chatgpt_auth"; "from_external_chatgpt_tokens"; "Some"; "clone"; "header_auth"; "fedramp_chatgpt_auth"; "new"; "cyber_response"; "json"; "is_fedramp_account"; "context"; "set_external_auth"; "StaticExternalAuth"; "join"; "add_context"; "as_ref"; "expect"; "timeout"; "from_secs"; "notified" ];
      steps = [ (Expect, "gated response");
        (Expect, "inspect request");
        (Assert_eq, "requests.len(), 1");
        (Assert, "requests[0].headers.iter().any(|header| { header.name.eq_ignore_ascii_case(\"chatgpt-account-id\") && header.value == \"account-a\" })");
        (Assert_eq, "requests[0] .headers .iter() .any(|header| header.name.eq_ignore_ascii_case(\"x-openai-fedramp\")), request_is_fedramp");
        (Assert_eq, "metadata, Some(expected_metadata(\"unknown\", json!([]))), \"auth change after the request: {description}\"") ] }
end

module CodexMcpSrcPaginationTests = struct
  let collects_all_pages_including_an_empty_cursor () : scenario =
    { name = "collects_all_pages_including_an_empty_cursor"; source = "codex-mcp/src/pagination_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "clone"; "collect_paginated"; "and_then"; "lock"; "expect"; "push"; "as_deref"; "Ok"; "Some"; "to_string"; "Err"; "anyhow" ];
      steps = [ (Expect, "request lock");
        (Expect, "paginated request succeeds");
        (Assert_eq, "pages, vec![\"first\", \"second\", \"third\"]");
        (Assert_eq, "*requests.lock().expect(\"request lock\"), vec![None, Some(String::new()), Some(\"last\".to_string())]");
        (Expect, "request lock") ] }
  let rejects_nonconsecutive_repeated_cursors () : scenario =
    { name = "rejects_nonconsecutive_repeated_cursors"; source = "codex-mcp/src/pagination_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "collect_paginated"; "and_then"; "as_deref"; "Some"; "Err"; "anyhow"; "Ok"; "new"; "to_string"; "expect_err" ];
      steps = [ (Assert_eq, "error.to_string(), \"resources/list returned a repeated pagination cursor\"") ] }
  let rejects_excessive_pagination_before_fetching_another_page () : scenario =
    { name = "rejects_excessive_pagination_before_fetching_another_page"; source = "codex-mcp/src/pagination_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "clone"; "collect_paginated"; "fetch_add"; "Ok"; "Some"; "to_string"; "expect_err"; "load" ];
      steps = [ (Assert_eq, "error.to_string(), format!(\"tools/list exceeded the pagination limit of {MAX_MCP_CATALOG_PAGES} pages\")");
        (Assert_eq, "requests.load(Ordering::Relaxed), MAX_MCP_CATALOG_PAGES") ] }
  let rejects_a_page_exceeding_the_catalog_item_limit () : scenario =
    { name = "rejects_a_page_exceeding_the_catalog_item_limit"; source = "codex-mcp/src/pagination_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "collect_paginated"; "Ok"; "expect_err"; "to_string" ];
      steps = [ (Assert_eq, "error.to_string(), format!(\"tools/list exceeded the catalog limit of {MAX_MCP_CATALOG_ITEMS} items\")") ] }
  let rejects_a_catalog_exceeding_the_item_limit_across_pages () : scenario =
    { name = "rejects_a_catalog_exceeding_the_item_limit_across_pages"; source = "codex-mcp/src/pagination_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "collect_paginated"; "and_then"; "Ok"; "Some"; "to_string"; "Err"; "anyhow"; "expect_err" ];
      steps = [ (Assert_eq, "error.to_string(), format!(\"tools/list exceeded the catalog limit of {MAX_MCP_CATALOG_ITEMS} items\")") ] }
  let rejects_oversized_pagination_cursors_before_following_them () : scenario =
    { name = "rejects_oversized_pagination_cursors_before_following_them"; source = "codex-mcp/src/pagination_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "clone"; "collect_paginated"; "fetch_add"; "Ok"; "Some"; "repeat"; "expect_err"; "to_string"; "load" ];
      steps = [ (Assert_eq, "error.to_string(), format!( \"resources/list returned a pagination cursor exceeding {MAX_MCP_PAGINATION_CURSOR_BYTES} bytes\" )");
        (Assert_eq, "requests.load(Ordering::Relaxed), 1") ] }
  let forwards_page_failures () : scenario =
    { name = "forwards_page_failures"; source = "codex-mcp/src/pagination_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "collect_paginated"; "anyhow"; "expect_err"; "to_string" ];
      steps = [ (Assert_eq, "error.to_string(), \"page failed\"") ] }
  let applies_a_default_timeout_when_no_timeout_is_configured () : scenario =
    { name = "applies_a_default_timeout_when_no_timeout_is_configured"; source = "codex-mcp/src/pagination_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "collect_paginated"; "sleep"; "from_secs"; "Ok"; "new"; "expect_err"; "to_string" ];
      steps = [ (Assert_eq, "error.to_string(), \"resources/list pagination timed out after 30s\"") ] }
  let applies_one_timeout_across_individually_timely_pages () : scenario =
    { name = "applies_one_timeout_across_individually_timely_pages"; source = "codex-mcp/src/pagination_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "clone"; "collect_paginated"; "Some"; "from_secs"; "and_then"; "lock"; "expect"; "push"; "sleep"; "as_deref"; "Ok"; "to_string"; "Err"; "anyhow"; "expect_err" ];
      steps = [ (Expect, "request lock");
        (Assert_eq, "error.to_string(), \"tools/list pagination timed out after 5s\"");
        (Assert_eq, "*requests.lock().expect(\"request lock\"), vec![None, Some(\"second\".to_string()), Some(\"third\".to_string())]");
        (Expect, "request lock") ] }
end

module CodexMcpSrcOpenaiDocsSourceAttributionTests = struct
  let attributes_only_docs_mcp_requests () : scenario =
    { name = "attributes_only_docs_mcp_requests"; source = "codex-mcp/src/openai_docs_source_attribution_tests.rs";
      is_test = true; is_async = true; should_panic = false;
      calls = [ "new"; "default"; "maybe_with_openai_docs_source_attribution"; "clone"; "http_request_stream"; "request"; "http_request"; "lock"; "unwrap"; "as_slice" ];
      steps = [ (Assert_eq, "recording_client.urls.lock().unwrap().as_slice(), [ OPENAI_DEVELOPER_DOCS_MCP_CODEX_URL, \"https://developers.openai.com/.well-known/oauth-protected-resource/mcp\", ]") ] }
  let leaves_other_mcp_clients_unwrapped () : scenario =
    { name = "leaves_other_mcp_clients_unwrapped"; source = "codex-mcp/src/openai_docs_source_attribution_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "new"; "default"; "maybe_with_openai_docs_source_attribution"; "clone"; "ptr_eq" ];
      steps = [ (Assert, "Arc::ptr_eq( &http_client, &(recording_client as Arc<dyn HttpClient>) )") ] }
end

module CodexMcpSrcParentSocketTests = struct
  let parent_binding_is_scoped_to_the_runtime_and_resolved_plugin_declaration () : scenario =
    { name = "parent_binding_is_scoped_to_the_runtime_and_resolved_plugin_declaration"; source = "codex-mcp/src/parent_socket_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "test_mcp_config"; "temp_dir"; "clone"; "from_value"; "unwrap"; "from_plugin"; "to_string"; "new"; "builder"; "register"; "build"; "effective_mcp_server"; "server_by_name"; "plugin"; "resolve"; "Some"; "from_config" ];
      steps = [ (Assert_eq, "resolve(&host, vec![original.clone()]), Some(serde_json::from_value(endpoint).unwrap())");
        (Assert_eq, "resolve(&isolated, vec![original.clone()]), None");
        (Assert_eq, "resolve(&host, vec![plugin(\"plugin@other\", config.clone())]), None");
        (Assert_eq, "resolve(&host, vec![plugin(\"plugin@marketplace\", old)]), None");
        (Assert_eq, "resolve(&host, vec![original, shadow]), None") ] }
  let each_registration_requires_its_own_unique_match () : scenario =
    { name = "each_registration_requires_its_own_unique_match"; source = "codex-mcp/src/parent_socket_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "json"; "endpoint"; "builder"; "from_value"; "unwrap"; "register"; "from_plugin"; "to_string"; "new"; "build"; "for_registration"; "server_by_name"; "Some"; "clone"; "resolve" ];
      steps = [ (Assert_eq, "resolve(&bindings, \"first\"), first_socket");
        (Assert_eq, "resolve(&bindings, \"second\"), second_socket");
        (Assert_eq, "resolve(&bindings, \"first\"), None");
        (Assert_eq, "resolve(&bindings, \"second\"), second_socket") ] }
end

module CodexMcpSrcSandboxMetadataTests = struct
  let sandbox_state_serializes_skip_missing_entries_as_missing_path_behavior () : scenario =
    { name = "sandbox_state_serializes_skip_missing_entries_as_missing_path_behavior"; source = "codex-mcp/src/sandbox_metadata_tests.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "from_host_native_path"; "current_dir"; "expect"; "workspace_write"; "to_value"; "to_string"; "contains"; "pointer"; "and_then"; "iter"; "filter"; "get"; "Some"; "is_empty"; "all"; "matches"; "from_value"; "clone"; "json" ];
      steps = [ (Expect, "current directory should be available");
        (Expect, "current directory should convert to a URI");
        (Expect, "serialize sandbox state");
        (Expect, "serialize JSON text");
        (Assert, "!serialized_text.contains(\"generated_default_path\"), \"MCP sandbox metadata must preserve FileSystemPath's stable wire variants\"");
        (Assert, "!serialized_text.contains(\"generated_default_special\"), \"MCP sandbox metadata must preserve FileSystemPath's stable wire variants\"");
        (Expect, "workspace-write profile should contain filesystem entries");
        (Assert, "!skip_missing_entries.is_empty(), \"skip-missing entries should be represented as optional missing_path_behavior\"");
        (Assert, "skip_missing_entries.iter().all(|entry| { matches!( entry.pointer(\"/path/type\").and_then(Value::as_str), Some(\"path\" | \"special\") ) }), \"skip-missing entries should use the stable path/special variants\"");
        (Expect, "deserialize legacy sandbox state");
        (Assert_eq, "deserialized, sandbox_state");
        (Expect, "extended state");
        (Assert_eq, "deserialized, sandbox_state") ] }
end

module CodexMcpSrcResourceOrigin = struct
  let hosted_links_use_the_returning_account_and_leave_widgets_alone () : scenario =
    { name = "hosted_links_use_the_returning_account_and_leave_widgets_alone"; source = "codex-mcp/src/resource_origin.rs";
      is_test = true; is_async = false; should_panic = false;
      calls = [ "default"; "Ok"; "McpToolCallEnd"; "from_value"; "json"; "observe"; "call"; "find_link"; "is_err"; "find_widget"; "annotate_links"; "as_deref"; "Some"; "is_ok" ];
      steps = [ (Assert, "origins.find_link(\"legacy\", \"package://one\").is_err()");
        (Assert_eq, "origins.find_widget(\"first\")?.uri, \"ui://widget\"");
        (Assert_eq, "blocks, vec![ json!({\"type\":\"resource_link\",\"uri\":\"package://one\",\"origin_call_id\":\"first\"}), json!({\"type\":\"resource_link\",\"uri\":\"plugin://manifest\"}), json!({\"type\":\"resource_link\",\"uri\":\"SKILL://example\"}), ]");
        (Assert, "origins.find_link(\"first\", \"package://other\").is_err()");
        (Assert_eq, "origins.find_link(\"first\", uri)?.link_id.as_deref(), Some(\"work\")");
        (Assert_eq, "origins.find_link(\"second\", uri)?.link_id.as_deref(), Some(\"personal\")");
        (Assert, "origins.find_link(\"first\", \"package://one\").is_err()");
        (Assert, "origins.find_link(\"second\", \"package://one\").is_ok()");
        (Assert, "origins .find_link(\"mismatch\", \"package://one\")? .ambiguous_account") ] }
end

let all_scenarios =
  [ CodexMcpSrcCatalogTests.plugin_source ();
    CodexMcpSrcCatalogTests.selected_plugin_source ();
    CodexMcpSrcCatalogTests.compatibility_source ();
    CodexMcpSrcCatalogTests.extension_source ();
    CodexMcpSrcCatalogTests.executor_credential_policy_survives_catalog_rebuilds_and_materialization ();
    CodexMcpSrcCatalogTests.materialized_server_requires_catalog_registration ();
    CodexMcpSrcCatalogTests.selected_plugin_credential_policy_follows_origin_and_survives_catalog_rebuild ();
    CodexMcpSrcCatalogTests.plugin_host_root_is_retained_in_catalog_identity ();
    CodexMcpSrcCatalogTests.ema_policy_survives_rebuilds_and_rebinds_materialized_servers ();
    CodexMcpSrcCatalogTests.rejected_plugin_ema_registration_does_not_veto_hosted_apps ();
    CodexMcpSrcCatalogTests.source_precedence_preserves_the_winning_registration ();
    CodexMcpSrcCatalogTests.disabled_veto_only_disables_the_winning_registration ();
    CodexMcpSrcCatalogTests.disabled_winner_remains_a_veto_when_the_catalog_is_extended ();
    CodexMcpSrcCatalogTests.disabled_discovered_plugin_remains_a_veto_for_runtime_overlays ();
    CodexMcpSrcCatalogTests.earlier_plugin_wins_with_an_explicit_conflict ();
    CodexMcpSrcCatalogTests.selected_plugins_override_discovered_plugins_but_not_config ();
    CodexMcpSrcCatalogTests.disabled_selected_plugin_does_not_veto_runtime_overlays ();
    CodexMcpSrcCatalogTests.equal_precedence_uses_insertion_order_not_source_identity ();
    CodexMcpSrcCatalogTests.extension_protocol_mode_follows_the_winner_through_materialization ();
    CodexMcpSrcCatalogTests.request_auth_provider_survives_materialization_for_the_same_transport ();
    CodexMcpSrcCatalogTests.environment_policy_exempts_only_explicitly_host_owned_apps ();
    CodexMcpSrcCatalogTests.environment_policy_preserves_selected_plugin_and_empty_server_allowlist_semantics ();
    CodexMcpSrcCatalogTests.retired_plugin_ema_does_not_veto_a_later_runtime_registration ();
    CodexMcpSrcPluginConfigTests.plugin_root_uri ();
    CodexMcpSrcPluginConfigTests.agent_plugin_placeholder_expansion_is_single_pass ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_expands_reserved_paths_and_maps_transports ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_handles_portable_path_and_http_edge_cases ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_skips_invalid_server_without_disabling_siblings ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_preserves_server_named_mcp_servers ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_preserves_arbitrary_server_names ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_rejects_explicit_null_optional_fields ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_rejects_reserved_environment_aliases_case_insensitively ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_overlays_windows_environment_case_insensitively ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_resolves_root_before_collapsing_parent_components ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_rejects_missing_descendant_below_escaping_symlink ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_enforces_closed_transport_and_path_semantics ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_rejects_drive_relative_windows_command ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_treats_args_and_env_as_opaque_after_expansion ();
    CodexMcpSrcPluginConfigTests.agent_plugin_mcp_rejects_unsupported_schema ();
    CodexMcpSrcPluginConfigTests.stdio_server ();
    CodexMcpSrcPluginConfigTests.declared_placement_preserves_local_plugin_normalization ();
    CodexMcpSrcPluginConfigTests.native_plugin_mcp_cannot_self_declare_ema_auth ();
    CodexMcpSrcPluginConfigTests.environment_placement_forces_authority_and_defaults_null_cwd ();
    CodexMcpSrcPluginConfigTests.environment_placement_resolves_relative_cwd_beneath_plugin_root ();
    CodexMcpSrcPluginConfigTests.executor_environment_placement_resolves_foreign_uri_cwd ();
    CodexMcpSrcPluginConfigTests.environment_placement_rejects_relative_cwd_that_escapes_package ();
    CodexMcpSrcPluginConfigTests.environment_placement_rejects_orchestrator_env_vars ();
    CodexMcpSrcPluginConfigTests.remote_environment_placement_preserves_bearer_and_rejects_header_env_references ();
    CodexMcpSrcPluginConfigTests.local_environment_placement_preserves_http_env_references ();
    CodexMcpSrcPluginConfigTests.local_environment_placement_preserves_local_env_vars ();
    CodexMcpSrcPluginConfigTests.local_environment_placement_rejects_remote_env_vars ();
    CodexMcpSrcBindingTests.test_step ();
    CodexMcpSrcBindingTests.prepared_call_keeps_captured_connection_and_authority_after_refresh ();
    CodexMcpSrcBindingTests.prepared_call_does_not_reroute_after_captured_connection_closes ();
    CodexMcpSrcBindingTests.prepared_call_is_rejected_after_catalog_refresh ();
    CodexMcpSrcBindingTests.stale_prepared_call_does_not_run_preparation_or_admission ();
    CodexMcpSrcBindingTests.preparation_holds_catalog_authority_until_it_finishes ();
    CodexMcpSrcBindingTests.sandbox_executable_requires_local_stdio_and_a_full_cli ();
    CodexMcpSrcClientCapabilitiesTests.selects_only_supported_mcp_extensions ();
    CodexMcpSrcClientCapabilitiesTests.normalizes_legacy_form_capability_into_extensions ();
    CodexMcpSrcClientCapabilitiesTests.user_verification_is_projected_only_to_the_host_owned_plugin_service ();
    CodexMcpSrcClientToolCatalogTests.live_calls_release_catalog_state_and_cancellation_unblocks_refresh ();
    CodexMcpSrcClientToolCatalogTests.accepted_task_does_not_block_refresh_or_new_calls ();
    CodexMcpSrcClientToolCatalogTests.nested_call_can_run_after_an_equivalent_broadcast ();
    CodexMcpSrcCodexAppsFileParamsTests.declared_openai_file_fields_treat_names_literally ();
    CodexMcpSrcCodexAppsFileParamsTests.prepare_openai_file_params_for_model_masks_file_params ();
    CodexMcpSrcCodexAppsFileParamsTests.prepare_openai_file_params_for_model_derives_supported_optional_fields ();
    CodexMcpSrcCodexAppsFileParamsTests.prepare_openai_file_params_for_model_leaves_tools_without_file_params_unchanged ();
    CodexMcpSrcServerTests.remote_http_connections_track_host_headers_but_not_executor_bearer_tokens ();
    CodexMcpSrcServerTests.explicit_authorization_server ();
    CodexMcpSrcServerTests.connection_identity_does_not_reuse_connections_across_credential_policies ();
    CodexMcpSrcServerTests.connection_identity_tracks_the_request_auth_provider ();
    CodexMcpSrcServerTests.executor_connection_identity_does_not_capture_host_environment_values ();
    CodexMcpSrcServerTests.http_tool_catalog_cache_isolates_credential_policies_and_upstreams ();
    CodexMcpSrcTrustedAccessTests.header_auth ();
    CodexMcpSrcTrustedAccessTests.fedramp_chatgpt_auth ();
    CodexMcpSrcTrustedAccessTests.cyber_response ();
    CodexMcpSrcTrustedAccessTests.expected_metadata ();
    CodexMcpSrcTrustedAccessTests.delivers_account_bound_verified_access_to_the_calling_plugin ();
    CodexMcpSrcTrustedAccessTests.rejects_auth_without_a_nonempty_account_id ();
    CodexMcpSrcTrustedAccessTests.rejects_api_key_authentication_without_sending_credentials ();
    CodexMcpSrcTrustedAccessTests.rejects_initial_unsupported_auth_after_switch_to_chatgpt ();
    CodexMcpSrcTrustedAccessTests.maps_verified_access_states_and_rejects_invalid_provider_responses ();
    CodexMcpSrcTrustedAccessTests.replaces_untrusted_entitlements_on_malformed_response ();
    CodexMcpSrcTrustedAccessTests.rejects_verified_access_response_larger_than_one_mebibyte ();
    CodexMcpSrcTrustedAccessTests.returns_unknown_at_the_lookup_deadline ();
    CodexMcpSrcTrustedAccessTests.rejects_duplicate_cyber_programs ();
    CodexMcpSrcTrustedAccessTests.rejects_identity_changes_before_sending_credentials ();
    CodexMcpSrcTrustedAccessTests.uses_the_checked_auth_snapshot_for_request_headers ();
    CodexMcpSrcTrustedAccessTests.rejects_identity_changes_while_request_is_in_flight ();
    CodexMcpSrcPaginationTests.collects_all_pages_including_an_empty_cursor ();
    CodexMcpSrcPaginationTests.rejects_nonconsecutive_repeated_cursors ();
    CodexMcpSrcPaginationTests.rejects_excessive_pagination_before_fetching_another_page ();
    CodexMcpSrcPaginationTests.rejects_a_page_exceeding_the_catalog_item_limit ();
    CodexMcpSrcPaginationTests.rejects_a_catalog_exceeding_the_item_limit_across_pages ();
    CodexMcpSrcPaginationTests.rejects_oversized_pagination_cursors_before_following_them ();
    CodexMcpSrcPaginationTests.forwards_page_failures ();
    CodexMcpSrcPaginationTests.applies_a_default_timeout_when_no_timeout_is_configured ();
    CodexMcpSrcPaginationTests.applies_one_timeout_across_individually_timely_pages ();
    CodexMcpSrcOpenaiDocsSourceAttributionTests.attributes_only_docs_mcp_requests ();
    CodexMcpSrcOpenaiDocsSourceAttributionTests.leaves_other_mcp_clients_unwrapped ();
    CodexMcpSrcParentSocketTests.parent_binding_is_scoped_to_the_runtime_and_resolved_plugin_declaration ();
    CodexMcpSrcParentSocketTests.each_registration_requires_its_own_unique_match ();
    CodexMcpSrcSandboxMetadataTests.sandbox_state_serializes_skip_missing_entries_as_missing_path_behavior ();
    CodexMcpSrcResourceOrigin.hosted_links_use_the_returning_account_and_leave_widgets_alone () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
