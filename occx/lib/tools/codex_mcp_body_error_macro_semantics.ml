(* Completeness deepening round 31 (2026-12-25, tools
   line): body-level error-construction macros
   [bail!]/[anyhow!]/[ensure!] (391 occurrences over
   the 18 owning crates; see
   codex_body_error_macro_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   codex-mcp share: 121 occurrences
   (bail 29, anyhow 86, ensure 6, qualified 38, test-file 26, in 30 files)
   semantic 1:1, each occurrence a record of source,
   line, kind, path-qualified flag and invocation
   text verbatim with whitespace outside string
   literals collapsed, in source order; nested
   invocations are separate occurrences.  ococ
   overlap: none (OCaml has no Rust anyhow macro
   surface); registered only, no replacement. *)

open Codex_body_error_macro_semantics

let bodied_occurrences = 121

let all_occurrences : error_macro list = [
  { source = "codex-mcp/src/auth_changes_tests.rs"; line = 55; kind = "bail"; qualified = true; text = "anyhow::bail!(\"unexpected elicitation\")" };
  { source = "codex-mcp/src/binding.rs"; line = 581; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!( \"tool call rejected because the catalog changed after `{server_name}/{tool_name}` was prepared\" )" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 68; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP server '{server}' was not ready for this step\")" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 82; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP server '{server}' was not ready for this step\")" };
  { source = "codex-mcp/src/binding_clients.rs"; line = 96; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP server '{server}' was not ready for this step\")" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 262; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected the old call to keep its environment permissions\")" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 278; kind = "bail"; qualified = true; text = "anyhow::bail!(\"expected thread permissions\")" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 458; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"stop after preparation\")" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 247; kind = "bail"; qualified = false; text = "bail!(\"MCP tool list changed during catalog refresh\")" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1596; kind = "anyhow"; qualified = false; text = "anyhow!(\"unknown MCP server '{server}'\")" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1600; kind = "bail"; qualified = false; text = "bail!( \"MCP server `{server}` is running in environment `{}`, expected `{environment_id}`\", view.metadata.environment_id )" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1634; kind = "anyhow"; qualified = false; text = "anyhow!(\"unknown MCP server '{server}'\")" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1636; kind = "bail"; qualified = false; text = "bail!(\"tool '{tool}' is disabled for MCP server '{server}'\")" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1655; kind = "anyhow"; qualified = false; text = "anyhow!(\"unknown MCP server '{server_key}'\")" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1669; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP server '{server_key}' is not connected\")" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1673; kind = "bail"; qualified = false; text = "bail!(\"MCP server '{server_key}' is not connected\")" };
  { source = "codex-mcp/src/connection_manager/network_policy.rs"; line = 73; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"{error:#}\")" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 148; kind = "anyhow"; qualified = false; text = "anyhow!(\"unexpected elicitation\")" };
  { source = "codex-mcp/src/connection_manager/required.rs"; line = 60; kind = "anyhow"; qualified = false; text = "anyhow!( \"required MCP servers failed to initialize: {details}\" )" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 222; kind = "anyhow"; qualified = false; text = "anyhow!(\"unknown MCP server '{name}'\")" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 229; kind = "anyhow"; qualified = false; text = "anyhow!(\"unknown MCP server '{key}'\")" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 255; kind = "ensure"; qualified = true; text = "anyhow::ensure!( key.connection.ptr_eq(&Arc::downgrade(self)), \"Apps connection was replaced\" )" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 262; kind = "bail"; qualified = true; text = "anyhow::bail!(\"Apps startup cancelled\")" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 266; kind = "ensure"; qualified = true; text = "anyhow::ensure!( Some(key) == runtime.resource_cache_key(CODEX_APPS_MCP_SERVER_NAME) && auth == runtime.auth_cache_key_for_server(CODEX_APPS_MCP_SERVER_NAME), \"Apps connection changed during catalog discovery\" )" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 878; kind = "ensure"; qualified = true; text = "anyhow::ensure!(matches.next().is_none(), \"App hook tool name is ambiguous\")" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 938; kind = "anyhow"; qualified = false; text = "anyhow!(\"unknown MCP server '{CODEX_APPS_MCP_SERVER_NAME}'\")" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 974; kind = "anyhow"; qualified = false; text = "anyhow!(\"unknown MCP server '{CODEX_APPS_MCP_SERVER_NAME}'\")" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1028; kind = "anyhow"; qualified = false; text = "anyhow!(\"unknown MCP server '{CODEX_APPS_MCP_SERVER_NAME}'\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 564; kind = "anyhow"; qualified = false; text = "anyhow!(\"unexpected elicitation\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 890; kind = "anyhow"; qualified = false; text = "anyhow!(\"Auth required for server\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1076; kind = "anyhow"; qualified = false; text = "anyhow!(\"unexpected elicitation\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5875; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"OAuth is unsupported\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5899; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"Auth required for server\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6051; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"boom\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6066; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"request timed out\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6088; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(error)" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6557; kind = "anyhow"; qualified = false; text = "anyhow!(\"unrelated preparation reached\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6757; kind = "bail"; qualified = true; text = "anyhow::bail!(\"stop after preparation\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6929; kind = "anyhow"; qualified = false; text = "anyhow!(\"pending startup should still be running\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6984; kind = "anyhow"; qualified = false; text = "anyhow!(\"pending startup should remain available for test cleanup\")" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7527; kind = "anyhow"; qualified = false; text = "anyhow!(\"unexpected elicitation\")" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 486; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"timed out waiting for the MCP server to open a connection lease\")" };
  { source = "codex-mcp/src/elicitation.rs"; line = 250; kind = "anyhow"; qualified = false; text = "anyhow!(\"elicitation request router unavailable\")" };
  { source = "codex-mcp/src/elicitation.rs"; line = 320; kind = "anyhow"; qualified = false; text = "anyhow!(\"elicitation request not found\")" };
  { source = "codex-mcp/src/elicitation.rs"; line = 323; kind = "anyhow"; qualified = false; text = "anyhow!(\"elicitation response receiver closed\")" };
  { source = "codex-mcp/src/elicitation.rs"; line = 387; kind = "anyhow"; qualified = false; text = "anyhow!(\"elicitation request router unavailable\")" };
  { source = "codex-mcp/src/elicitation.rs"; line = 388; kind = "ensure"; qualified = true; text = "anyhow::ensure!( state.phase == RouterPhase::Open, \"elicitation request router closed\" )" };
  { source = "codex-mcp/src/elicitation.rs"; line = 411; kind = "anyhow"; qualified = false; text = "anyhow!(\"elicitation request router unavailable\")" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 87; kind = "bail"; qualified = false; text = "bail!(EmaAuthFailure::ReauthenticationRequired)" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 144; kind = "bail"; qualified = false; text = "bail!(codex_rmcp_client::EmaTokenSourceError::new( codex_rmcp_client::EmaCredentialKind::Account, EmaAuthFailure::ReauthenticationRequired, ))" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 234; kind = "bail"; qualified = false; text = "bail!(\"enterprise MCP requires an enabled, directly configured server\")" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 295; kind = "anyhow"; qualified = false; text = "anyhow!(EmaErrorDetail::new(\"failed to read enterprise credentials\"))" };
  { source = "codex-mcp/src/ema_auth.rs"; line = 301; kind = "anyhow"; qualified = false; text = "anyhow!(EmaErrorDetail::new( \"enterprise credential read task failed\" ))" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 163; kind = "bail"; qualified = false; text = "bail!(EmaAuthFailure::ReauthenticationRequired)" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 171; kind = "bail"; qualified = false; text = "bail!(EmaAuthFailure::InsufficientUserAuthentication { grant_source: EmaInvalidGrantSource::EnterpriseIdentity })" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 214; kind = "bail"; qualified = false; text = "bail!(EmaAuthFailure::ReauthenticationRequired)" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 222; kind = "bail"; qualified = false; text = "bail!(EmaAuthFailure::InsufficientUserAuthentication { grant_source: EmaInvalidGrantSource::EnterpriseIdentity, })" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 286; kind = "bail"; qualified = false; text = "bail!(EmaAuthFailure::ReauthenticationRequired)" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 324; kind = "bail"; qualified = false; text = "bail!(EmaTokenSourceError::unexpected(EmaCredentialKind::Account))" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 342; kind = "bail"; qualified = false; text = "bail!(EmaTokenSourceError::unexpected(EmaCredentialKind::Account))" };
  { source = "codex-mcp/src/event_stream.rs"; line = 69; kind = "bail"; qualified = false; text = "bail!(\"event subscription access changed\")" };
  { source = "codex-mcp/src/event_stream.rs"; line = 75; kind = "bail"; qualified = false; text = "bail!(\"event subscription account changed\")" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 305; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"{error}\")" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 562; kind = "anyhow"; qualified = false; text = "anyhow!(OAuthProviderError::new( Some(\"invalid_scope\".to_string()), Some(\"scope rejected\".to_string()), ))" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 576; kind = "anyhow"; qualified = false; text = "anyhow!(\"timed out waiting for OAuth callback\")" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 170; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"provider temporarily unavailable\")" };
  { source = "codex-mcp/src/pagination.rs"; line = 45; kind = "anyhow"; qualified = false; text = "anyhow!( \"{method} exceeded the pagination limit of {MAX_MCP_CATALOG_PAGES} pages\" )" };
  { source = "codex-mcp/src/pagination.rs"; line = 55; kind = "anyhow"; qualified = false; text = "anyhow!( \"{method} exceeded the catalog limit of {max_items} items\" )" };
  { source = "codex-mcp/src/pagination.rs"; line = 65; kind = "anyhow"; qualified = false; text = "anyhow!( \"{method} returned a pagination cursor exceeding {MAX_MCP_PAGINATION_CURSOR_BYTES} bytes\" )" };
  { source = "codex-mcp/src/pagination.rs"; line = 70; kind = "anyhow"; qualified = false; text = "anyhow!(\"{method} returned a repeated pagination cursor\")" };
  { source = "codex-mcp/src/pagination.rs"; line = 79; kind = "anyhow"; qualified = false; text = "anyhow!(\"{method} pagination timed out after {timeout:?}\")" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 29; kind = "anyhow"; qualified = false; text = "anyhow!(\"unexpected cursor: {cursor}\")" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 54; kind = "anyhow"; qualified = false; text = "anyhow!(\"unexpected cursor: {cursor}\")" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 119; kind = "anyhow"; qualified = false; text = "anyhow!(\"unexpected cursor: {cursor}\")" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 168; kind = "anyhow"; qualified = false; text = "anyhow!(\"page failed\")" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 211; kind = "anyhow"; qualified = false; text = "anyhow!(\"unexpected cursor: {cursor}\")" };
  { source = "codex-mcp/src/resource_client.rs"; line = 126; kind = "anyhow"; qualified = false; text = "anyhow!(\"hosted MCP event server was removed\")" };
  { source = "codex-mcp/src/resource_client.rs"; line = 289; kind = "anyhow"; qualified = false; text = "anyhow!(\"unknown MCP server '{server}'\")" };
  { source = "codex-mcp/src/resource_client.rs"; line = 333; kind = "anyhow"; qualified = false; text = "anyhow!(\"resources/list returned an unexpected MCP result\")" };
  { source = "codex-mcp/src/resource_client.rs"; line = 376; kind = "anyhow"; qualified = false; text = "anyhow!(\"events/list returned an unexpected MCP result\")" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 263; kind = "bail"; qualified = true; text = "anyhow::bail!(\"originating MCP tool call does not match the requested resource\")" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 266; kind = "bail"; qualified = true; text = "anyhow::bail!(\"originating MCP tool call has ambiguous account selection\")" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 274; kind = "bail"; qualified = true; text = "anyhow::bail!(\"originating MCP tool connector does not match its app context\")" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 277; kind = "bail"; qualified = true; text = "anyhow::bail!(\"originating MCP tool link does not match its app context\")" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 292; kind = "bail"; qualified = true; text = "anyhow::bail!(\"originating MCP tool is disabled by app configuration\")" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 420; kind = "anyhow"; qualified = false; text = "anyhow!( \"MCP client startup timed out after {startup_timeout:?}\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1218; kind = "anyhow"; qualified = false; text = "anyhow!( \"MCP server '{server_name}' requires executor-side environment credential resolution; update the executor to a version that supports it (host fallback is disabled)\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1226; kind = "anyhow"; qualified = false; text = "anyhow!( \"Environment variable {env_var} for MCP server '{server_name}' is empty\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1233; kind = "anyhow"; qualified = false; text = "anyhow!( \"Environment variable {env_var} for MCP server '{server_name}' is not set\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1236; kind = "anyhow"; qualified = false; text = "anyhow!( \"Environment variable {env_var} for MCP server '{server_name}' contains invalid Unicode\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1245; kind = "anyhow"; qualified = false; text = "anyhow!( \"Invalid MCP server name '{server_name}': must match pattern {pattern}\", pattern = re.as_str() )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1407; kind = "anyhow"; qualified = false; text = "anyhow!(\"tools/list startup timed out after {startup_timeout:?}\")" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1606; kind = "anyhow"; qualified = false; text = "anyhow!( \"executor-discovered MCP server '{server_name}' requires a remote HTTP transport without host environment headers or helpers\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1621; kind = "anyhow"; qualified = false; text = "anyhow!( \"MCP request preparation requires host-local HTTP\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1650; kind = "anyhow"; qualified = false; text = "anyhow!( \"in-process authentication for MCP server `{server_name}` requires host-local HTTP and no other credentials\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1657; kind = "anyhow"; qualified = false; text = "anyhow!( \"enterprise MCP requires a thread with an account owner\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1675; kind = "anyhow"; qualified = false; text = "anyhow!( \"executor-owned MCP server `{server_name}` cannot use hosted ChatGPT authentication; configure executor-owned credentials instead\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1680; kind = "anyhow"; qualified = false; text = "anyhow!(err)" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1695; kind = "anyhow"; qualified = false; text = "anyhow!(\"invalid parent socket protocol mode\")" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1699; kind = "anyhow"; qualified = false; text = "anyhow!(err)" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1737; kind = "anyhow"; qualified = false; text = "anyhow!(err)" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1760; kind = "anyhow"; qualified = false; text = "anyhow!( \"Desktop MCP requires a local, authenticated codex_app server\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1783; kind = "anyhow"; qualified = false; text = "anyhow!(error)" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1792; kind = "anyhow"; qualified = false; text = "anyhow!( \"non-local HTTP MCP server `{server_name}` did not resolve an execution environment\" )" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1799; kind = "anyhow"; qualified = false; text = "anyhow!(error)" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1889; kind = "anyhow"; qualified = false; text = "anyhow!( \"initial connection failed\" )" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 86; kind = "bail"; qualified = true; text = "anyhow::bail!(\"startup finished before the listing was released\")" };
  { source = "codex-mcp/src/rmcp_client/apps_startup_tests.rs"; line = 160; kind = "bail"; qualified = true; text = "anyhow::bail!(\"peer listed before cancellation\")" };
  { source = "codex-mcp/src/rmcp_client/managed_client.rs"; line = 53; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP connection lease has been released\")" };
  { source = "codex-mcp/src/rmcp_client/managed_client.rs"; line = 88; kind = "anyhow"; qualified = false; text = "anyhow!(\"MCP tool metadata must be an object\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 213; kind = "bail"; qualified = true; text = "anyhow::bail!(\"MCP server '{server}' is not registered by the hosted runtime\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 429; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"codex_apps MCP server is unavailable\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 954; kind = "ensure"; qualified = true; text = "anyhow::ensure!( *publication == generation && Arc::ptr_eq(&self.current.load(), &current) && auth_changes .as_ref() .is_none_or(|changes| matches!(changes.has_changed(), Ok(false))), \"App hook policy changed before dispatch\" )" };
  { source = "codex-mcp/src/runtime.rs"; line = 1004; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"MCP runtime is not configured\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 1043; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"unknown MCP server '{server}'\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 1064; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"unknown MCP server '{server}'\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 1266; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"Event subscriptions are unavailable for this task\")" };
  { source = "codex-mcp/src/runtime.rs"; line = 1667; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"reached refreshed call preparation\")" };
  { source = "codex-mcp/src/runtime/status.rs"; line = 47; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!(\"MCP runtime is not configured\")" };
  { source = "codex-mcp/src/tool_request_meta.rs"; line = 62; kind = "ensure"; qualified = true; text = "anyhow::ensure!( !meta.contains_key(&self.key), \"MCP request metadata already contains {}\", self.key )" };
  { source = "codex-mcp/src/tools.rs"; line = 101; kind = "anyhow"; qualified = true; text = "anyhow::anyhow!( \"MCP tool `{}/{}` is not available to the model\", self.server_name(), self.tool.name )" };
]
