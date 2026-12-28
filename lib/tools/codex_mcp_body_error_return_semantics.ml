(* Completeness deepening round 38 (2026-12-25, tools
   line): body-level [return Err(..)] error-constructor
   early returns (619 occurrences over the 18 owning
   crates; see codex_body_error_return_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the MCP share: 221 occurrences (test-file
   30; codex-mcp 60, rmcp-client 161; all 15
   [.context]/[.with_context] chains live here)
   semantic 1:1, each occurrence a record of source,
   line, end_line, kind ([Err] throughout), context
   (what immediately precedes the return), terminator
   ([;] or match-arm [,]) and return text verbatim
   with whitespace outside string literals collapsed,
   in source order.  ococ overlap: none (OCaml has no
   Rust [Result::Err] constructor-return surface);
   registered only, no replacement. *)

open Codex_body_error_return_semantics

let bodied_occurrences = 221

let all_occurrences : error_return list = [
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 91; end_line = 94;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(plugin_mcp_json_error(format!( \"unsupported Agent \
      Plugins MCP schema `{schema}`; supported schemas: {}\", \
      SUPPORTED_AGENT_PLUGIN_MCP_SCHEMA_URIS.join(\", \") )))" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 144; end_line = 144;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"Agent Plugins legacy SSE transport is not \
      supported by Codex\".to_string())" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 172; end_line = 175;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"Agent Plugins stdio command must be a bare \
      executable name or a contained `./` path\" .to_string(), )" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 182; end_line = 184;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"Agent Plugins stdio `env` cannot \
      override reserved variable `{reserved}`\" ))" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 193; end_line = 195;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"duplicate case-insensitive Agent \
      Plugins environment variable `{name}`\" ))" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 219; end_line = 222;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"Agent Plugins stdio `cwd` must be a contained \
      `./`, `${PLUGIN_ROOT}`, or `${PLUGIN_DATA}` path\" .to_string(), )" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 250; end_line = 252;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"Agent Plugins MCP `{field}` must use \
      its declared type when present\" ))" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 287; end_line = 287;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"Agent Plugins HTTP server requires a non-empty \
      `url`\".to_string())" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 292; end_line = 292;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"Agent Plugins MCP URL must be absolute HTTP or \
      HTTPS\".to_string())" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 295; end_line = 297;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"Agent Plugins MCP URL must not contain user \
      information or a fragment\".to_string(), )" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 306; end_line = 306;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"non-loopback Agent Plugins MCP endpoints must \
      use HTTPS\".to_string())" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 315; end_line = 317;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"duplicate case-insensitive Agent \
      Plugins HTTP header `{name}`\" ))" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 320; end_line = 320;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!(\"invalid Agent Plugins HTTP header name \
      `{name}`\"))" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 326; end_line = 328;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"invalid Agent Plugins HTTP header value \
      for `{name}`\" ))" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 422; end_line = 426;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"expanded path `{}` must remain within \
      `{}`\", value.display(), allowed_root.display() ))" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 446; end_line = 449;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"failed to resolve symlinked path \
      `{}`\", path.display() ))" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 452; end_line = 455;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"failed to resolve path `{}`: {err}\", \
      path.display() ))" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 461; end_line = 464;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"failed to resolve path `{}`: {err}\", \
      path.display() ))" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 468; end_line = 471;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"failed to resolve path `{}`: {err}\", \
      path.display() ))" };
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 475; end_line = 478;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"failed to resolve path `{}`: {err}\", \
      path.display() ))" };
  { source = "codex-mcp/src/auth.rs"; line = 98; end_line = 100;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::Build( \"MCP request auth owner \
      changed\".to_string(), ))" };
  { source = "codex-mcp/src/auth.rs"; line = 192; end_line = 195;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::Build( \"runtime authentication changed \
      the MCP connection's network policy\" .to_string(), ))" };
  { source = "codex-mcp/src/binding.rs"; line = 538; end_line = 541;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(codex_rmcp_client::request_timeout_error( \
      \"tools/call\", timeout, ))" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 156; end_line = 156;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StartupOutcomeError::Cancelled)" };
  { source = "codex-mcp/src/connection_manager/resources.rs"; line = 263; end_line = 263;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(error.into())" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 812; end_line = 812;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(unavailable())" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 285; end_line = 285;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(StartupOutcomeError::Cancelled)" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 368; end_line = 368;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StartupOutcomeError::Cancelled)" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 467; end_line = 467;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StartupOutcomeError::Cancelled)" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 95; end_line = 98;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(rmcp::ErrorData::internal_error( \"listing \
      cancelled\", /*data*/ None, ))" };
  { source = "codex-mcp/src/elicitation.rs"; line = 323; end_line = 323;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(anyhow!(\"elicitation response receiver closed\"))" };
  { source = "codex-mcp/src/elicitation.rs"; line = 404; end_line = 404;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error).context(delivery_context)" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 352; end_line = 352;
    kind = "Err"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "codex-mcp/src/pagination.rs"; line = 45; end_line = 47;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!( \"{method} exceeded the pagination limit \
      of {MAX_MCP_CATALOG_PAGES} pages\" ))" };
  { source = "codex-mcp/src/pagination.rs"; line = 55; end_line = 57;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!( \"{method} exceeded the catalog limit of \
      {max_items} items\" ))" };
  { source = "codex-mcp/src/pagination.rs"; line = 65; end_line = 67;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!( \"{method} returned a pagination cursor \
      exceeding {MAX_MCP_PAGINATION_CURSOR_BYTES} bytes\" ))" };
  { source = "codex-mcp/src/pagination.rs"; line = 70; end_line = 70;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!(\"{method} returned a repeated pagination \
      cursor\"))" };
  { source = "codex-mcp/src/pagination_tests.rs"; line = 54; end_line = 54;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(anyhow!(\"unexpected cursor: {cursor}\"))" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 191; end_line = 194;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"plugin MCP declarations cannot select ema_auth; \
      configure enterprise authentication in host policy\" .to_string(), )" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 213; end_line = 215;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"cwd `{configured_cwd}` must remain \
      within plugin root `{root}`\" ))" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 235; end_line = 238;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err( \"`env_http_headers` requires executor-side \
      environment resolution for an executor-owned HTTP MCP\" \
      .to_string(), )" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 256; end_line = 258;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"env_vars entry `{name}` cannot use \
      source `remote` in a local environment\" ))" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 262; end_line = 264;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"env_vars entry `{name}` cannot use \
      source `local` in an executor-owned plugin\" ))" };
  { source = "codex-mcp/src/resource_client.rs"; line = 333; end_line = 333;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(anyhow!(\"resources/list returned an unexpected \
      MCP result\"))" };
  { source = "codex-mcp/src/resource_client.rs"; line = 376; end_line = 376;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!(\"events/list returned an unexpected MCP \
      result\"))" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 396; end_line = 396;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error.into())" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 420; end_line = 422;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StartupOutcomeError::from(anyhow!( \"MCP client \
      startup timed out after {startup_timeout:?}\" )))" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 778; end_line = 778;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1218; end_line = 1220;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!( \"MCP server '{server_name}' requires \
      executor-side environment credential resolution; update the \
      executor to a version that supports it (host fallback is \
      disabled)\" ))" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1245; end_line = 1248;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!( \"Invalid MCP server name \
      '{server_name}': must match pattern {pattern}\", pattern = \
      re.as_str() ))" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1407; end_line = 1407;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!(\"tools/list startup timed out after \
      {startup_timeout:?}\").into())" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1606; end_line = 1608;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StartupOutcomeError::from(anyhow!( \
      \"executor-discovered MCP server '{server_name}' requires a remote \
      HTTP transport without host environment headers or helpers\" )))" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1621; end_line = 1623;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StartupOutcomeError::from(anyhow!( \"MCP request \
      preparation requires host-local HTTP\" )))" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1650; end_line = 1652;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StartupOutcomeError::from(anyhow!( \"in-process \
      authentication for MCP server `{server_name}` requires host-local \
      HTTP and no other credentials\" )))" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1675; end_line = 1677;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StartupOutcomeError::from(anyhow!( \
      \"executor-owned MCP server `{server_name}` cannot use hosted \
      ChatGPT authentication; configure executor-owned credentials \
      instead\" )))" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1760; end_line = 1763;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!( \"Desktop MCP requires a local, \
      authenticated codex_app server\" ) .into())" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1792; end_line = 1794;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StartupOutcomeError::from(anyhow!( \"non-local \
      HTTP MCP server `{server_name}` did not resolve an execution \
      environment\" )))" };
  { source = "codex-mcp/src/runtime.rs"; line = 1357; end_line = 1357;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"the MCP server is disabled by managed \
      requirements\".to_string())" };
  { source = "codex-mcp/src/runtime.rs"; line = 1368; end_line = 1368;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"HTTP headers helpers can only run in the local \
      environment\".to_string())" };
  { source = "codex-mcp/src/runtime.rs"; line = 1454; end_line = 1456;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(format!( \"HTTP headers helper for MCP server \
      `{server_name}` requires a local runtime\" ))" };
  { source = "rmcp-client/src/bin/rmcp_test_server.rs"; line = 112; end_line = 115;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(McpError::invalid_params( \"missing arguments for \
      echo tool\", None, ))" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 636; end_line = 636;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(McpError::invalid_params(\"expired tool-list \
      cursor\", None))" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 757; end_line = 761;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(McpError::new( \
      rmcp::model::ErrorCode::METHOD_NOT_FOUND, request.method, None, ))" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 875; end_line = 878;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(McpError::invalid_params( format!(\"missing \
      arguments for {} tool\", request.name), None, ))" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1096; end_line = 1099;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(McpError::invalid_params( \"barrier participants \
      must be greater than zero\", None, ))" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1103; end_line = 1106;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(McpError::invalid_params( \"barrier timeout must \
      be greater than zero\", None, ))" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1117; end_line = 1122;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(McpError::invalid_params( format!( \"barrier \
      {barrier_id} already registered with {existing} participants\" ), \
      None, ))" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1142; end_line = 1145;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(McpError::invalid_params( \"sync barrier wait \
      timed out\", None, ))" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1219; end_line = 1219;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(error.into())" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1223; end_line = 1223;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(\"MCP descendant unexpectedly escaped its Windows \
      job\".into())" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 122; end_line = 122;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(\"helper inherited ambient secret\".into())" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 133; end_line = 133;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(\"unexpected helper grant value\".into())" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 169; end_line = 169;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(err.into())" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 347; end_line = 350;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(McpError::invalid_params( \"missing arguments for \
      echo tool\", None, ))" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 465; end_line = 468;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(rmcp::ErrorData::invalid_params( format!(\"MCP \
      elicitation response _meta must be an object, got {meta}\"), None, \
      ))" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 151; end_line = 152;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error) .context(\"configured enterprise \
      authorization server issuer is invalid\")" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 158; end_line = 158;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "rmcp-client/src/ema_auth.rs"; line = 223; end_line = 223;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(error)" };
  { source = "rmcp-client/src/ema_exchange.rs"; line = 126; end_line = 129;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(exchange_error(EmaError::InvalidResponse { stage: \
      EmaExchangeStage::ResourceAuthorizationServer, message: \"access \
      token scope exceeds ID-JAG scope\", }))" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 99; end_line = 99;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(revoked_authority_error())" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 109; end_line = 112;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExecServerError::RequestNotSent( \"enterprise MCP \
      policy is updating or unavailable; retry after it is applied\" \
      .into(), ))" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 195; end_line = 198;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExecServerError::HttpRequest( \"refusing to send \
      enterprise bearer outside the configured MCP endpoint\" \
      .to_string(), ))" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 226; end_line = 228;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExecServerError::HttpRequest( \"enterprise MCP \
      bearer expired during credential validation\".to_string(), ))" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 261; end_line = 263;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(ExecServerError::AuthenticationRequired( \
      \"enterprise MCP bearer was rejected; reconnect to renew \
      authorization\".to_string(), ))" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 268; end_line = 270;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExecServerError::HttpRequest( \"enterprise MCP \
      redirects are not allowed\".to_string(), ))" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 82; end_line = 83;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return \
      Err(anyhow::Error::new(EmaAuthFailure::ReauthenticationRequired) \
      .context(\"credentials were removed\"))" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 107; end_line = 107;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "rmcp-client/src/ema_http_client_tests.rs"; line = 117; end_line = 117;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return \
      Err(anyhow::Error::new(EmaAuthFailure::ReauthenticationRequired))" };
  { source = "rmcp-client/src/ema_identity.rs"; line = 83; end_line = 85;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ema_reauthentication_required( \"Codex account has \
      no refresh token; sign in again\", ))" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 315; end_line = 315;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "rmcp-client/src/enterprise_oauth_login_tests.rs"; line = 696; end_line = 696;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(keyring::Error::Invalid(\"account\".into(), \
      user.into()))" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 91; end_line = 93;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(LineTooLong { max_line_bytes: self.max_line_bytes, \
      })" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 103; end_line = 105;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(LineTooLong { max_line_bytes: self.max_line_bytes, \
      })" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 359; end_line = 359;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(self.close_for_lost_output(expected_seq, \
      chunk.seq))" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 373; end_line = 373;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(self.close_for_lost_output(expected_seq, \
      next_output_seq))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 232; end_line = 234;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::UnexpectedServerResponse( \
      \"timed out waiting for MCP cleanup credentials\".into(), ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 299; end_line = 301;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::UnexpectedServerResponse( \
      format!(\"DELETE returned HTTP {}\", response.status).into(), ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 459; end_line = 459;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::TransportChannelClosed)" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 509; end_line = 509;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::Client(error))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 529; end_line = 531;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::Client( \
      StreamableHttpClientAdapterError::SessionExpired404, ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 549; end_line = 551;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return \
      Err(StreamableHttpError::AuthRequired(AuthRequiredError::new( \
      challenges.join(\", \"), )))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 557; end_line = 562;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::InsufficientScope( \
      InsufficientScopeError::new( challenge.www_authenticate_header, \
      challenge.required_scope, ), ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 577; end_line = 583;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::UnexpectedServerResponse( \
      format!( \"expected acknowledgement for MCP reply, got HTTP {}\", \
      response.status ) .into(), ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 611; end_line = 617;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::UnexpectedServerResponse( \
      format!( \"server rejected discovery after offering a modern \
      protocol: {}\", error.error ) .into(), ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 638; end_line = 638;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(error)" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 710; end_line = 710;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(retry())" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 714; end_line = 714;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(http_error())" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 719; end_line = 719;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(http_error())" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 757; end_line = 757;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(http_error())" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 770; end_line = 770;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(http_error())" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 802; end_line = 804;
    kind = "Err"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::UnexpectedServerResponse( \
      \"empty sse stream\".into(), ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1013; end_line = 1013;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::ServerDoesNotSupportSse)" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1016; end_line = 1018;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::Client( \
      StreamableHttpClientAdapterError::SessionExpired404, ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1021; end_line = 1023;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::UnexpectedServerResponse( \
      format!(\"GET returned HTTP {}\", response.status).into(), ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1029; end_line = 1031;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::UnexpectedContentType(Some( \
      content_type.to_string(), )))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1034; end_line = 1034;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::UnexpectedContentType(None))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1359; end_line = 1361;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::UnexpectedServerResponse( \
      \"server/discover error response did not match its request \
      ID\".into(), ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1433; end_line = 1435;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::Client( \
      StreamableHttpClientAdapterError::ResponseTooLarge { maximum_bytes \
      }, ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1488; end_line = 1491;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::new( io::ErrorKind::InvalidData, \
      \"oversized MCP SSE event was already rejected\", ))" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1542; end_line = 1545;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(io::Error::new( io::ErrorKind::InvalidData, \
      format!(\"MCP response body exceeds {maximum_bytes} bytes\"), ))" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 59; end_line = 61;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExecServerError::HttpRequest( \"MCP HTTP request \
      timed out\".to_string(), ))" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 109; end_line = 111;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExecServerError::HttpRequest( \"MCP HTTP redirect \
      to a different origin is not allowed\".to_string(), ))" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 119; end_line = 121;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExecServerError::HttpRequest( \"MCP HTTP redirects \
      for non-loopback hostnames require HTTPS\".to_string(), ))" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 124; end_line = 126;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExecServerError::HttpRequest( \"MCP HTTP request \
      exceeded the redirect limit\".to_string(), ))" };
  { source = "rmcp-client/src/http_headers.rs"; line = 238; end_line = 241;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExecServerError::HttpRequest( \"MCP HTTP redirect \
      cannot safely replay Proxy-Authorization credentials\" \
      .to_string(), ))" };
  { source = "rmcp-client/src/http_headers.rs"; line = 413; end_line = 415;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!( \"MCP HTTP headers helper returned a \
      reserved header\" ))" };
  { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 106; end_line = 106;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::last_os_error())" };
  { source = "rmcp-client/src/local_stdio_io/windows.rs"; line = 137; end_line = 137;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::last_os_error())" };
  { source = "rmcp-client/src/local_stdio_io/windows_tests.rs"; line = 65; end_line = 65;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::last_os_error())" };
  { source = "rmcp-client/src/oauth.rs"; line = 297; end_line = 297;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(error)" };
  { source = "rmcp-client/src/oauth.rs"; line = 754; end_line = 754;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error).context(\"failed to delete OAuth tokens \
      from keyring\")" };
  { source = "rmcp-client/src/oauth.rs"; line = 926; end_line = 926;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired)" };
  { source = "rmcp-client/src/oauth.rs"; line = 1323; end_line = 1326;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(err).context(format!( \"failed to read credentials \
      file at {}\", path.display() ))" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 208; end_line = 208;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired)" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 225; end_line = 225;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired)" };
  { source = "rmcp-client/src/oauth/credential_store.rs"; line = 228; end_line = 228;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::TokenExpired)" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 165; end_line = 167;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ema_reauthentication_required( \"enterprise \
      credentials changed; reconnect\", ))" };
  { source = "rmcp-client/src/oauth/ema_identity.rs"; line = 281; end_line = 283;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ema_reauthentication_required( \"enterprise IdP \
      identity changed; sign in again and reconnect\", ))" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 93; end_line = 98;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired).with_context(|| \
      { format!( \"OAuth refresh credentials for server {} are missing an \
      authorization server issuer; authorization required\", \
      tokens.server_name ) })" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 106; end_line = 111;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired).with_context(|| \
      { format!( \"OAuth metadata for server {} did not include an \
      authorization server issuer; authorization required\", \
      tokens.server_name ) })" };
  { source = "rmcp-client/src/oauth/issuer_binding.rs"; line = 115; end_line = 120;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired).with_context(|| \
      { format!( \"OAuth authorization server issuer changed for server \
      {}; authorization required\", tokens.server_name ) })" };
  { source = "rmcp-client/src/oauth/refresh_lock.rs"; line = 86; end_line = 86;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(std::io::Error::from(error))" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 133; end_line = 138;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired).with_context(|| \
      { format!( \"OAuth tokens for server {} were removed before \
      refresh; authorization required\", self.inner.server_name ) })" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 150; end_line = 155;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired).with_context(|| \
      { format!( \"OAuth refresh credentials for server {} could not be \
      bound to the previously validated issuer; authorization required\", \
      self.inner.server_name ) })" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 166; end_line = 171;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired).with_context(|| \
      { format!( \"OAuth tokens for server {} cannot be refreshed; \
      authorization required\", self.inner.server_name ) })" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 207; end_line = 212;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired).with_context(|| \
      { format!( \"failed to refresh OAuth tokens for server {}: \
      {error}\", self.inner.server_name ) })" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 272; end_line = 272;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 299; end_line = 299;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 326; end_line = 328;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired).context( \
      \"replacement MCP OAuth refresh credentials do not match the \
      validated issuer\", )" };
  { source = "rmcp-client/src/oauth/resolved_store.rs"; line = 213; end_line = 213;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired.into())" };
  { source = "rmcp-client/src/oauth/runtime.rs"; line = 151; end_line = 151;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired)" };
  { source = "rmcp-client/src/oauth/transport.rs"; line = 52; end_line = 52;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(error.into())" };
  { source = "rmcp-client/src/oauth/transport.rs"; line = 59; end_line = 59;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(StreamableHttpError::AuthRequired(challenge))" };
  { source = "rmcp-client/src/oauth_client_credentials.rs"; line = 44; end_line = 46;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::AuthorizationRequired).context( \
      \"Configured MCP OAuth client ID differs from stored credentials; \
      log in again\", )" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 228; end_line = 230;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(oauth_http_client_error( \
      OAuthHttpClientAdapterError::UnsupportedRedirectPolicy, ))" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 315; end_line = 319;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(oauth_http_client_error( \
      OAuthHttpClientAdapterError::ResponseBodyTooLarge { maximum_bytes: \
      MAX_OAUTH_HTTP_RESPONSE_BODY_BYTES, }, ))" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 358; end_line = 360;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(oauth_http_client_error( \
      OAuthHttpClientAdapterError::TooManyRedirects, ))" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 406; end_line = 408;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(oauth_http_client_error( \
      OAuthHttpClientAdapterError::AuthorizationMetadataIssuerOriginMismatch, \
      ))" };
  { source = "rmcp-client/src/parent_socket.rs"; line = 46; end_line = 49;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::new( io::ErrorKind::InvalidInput, \"MCP \
      socket requires an absolute path and positive host PID\", ))" };
  { source = "rmcp-client/src/parent_socket.rs"; line = 56; end_line = 59;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::new( io::ErrorKind::PermissionDenied, \
      \"MCP socket requires a user-owned directory with mode 0700\", ))" };
  { source = "rmcp-client/src/parent_socket.rs"; line = 64; end_line = 67;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::new( io::ErrorKind::PermissionDenied, \
      \"MCP socket owner differs from launch host\", ))" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 102; end_line = 102;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::last_os_error())" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 142; end_line = 145;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::new( io::ErrorKind::InvalidInput, \
      \"Invalid local MCP pipe address\", ))" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 174; end_line = 174;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::last_os_error())" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 177; end_line = 180;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::new( io::ErrorKind::PermissionDenied, \
      \"MCP pipe owner differs from launch host\", ))" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 184; end_line = 187;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::new( io::ErrorKind::PermissionDenied, \
      \"MCP pipe owner is in a different logon session\", ))" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 202; end_line = 202;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::last_os_error())" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 213; end_line = 213;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::last_os_error())" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 773; end_line = 773;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(anyhow!(err))" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 923; end_line = 923;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(anyhow!(error))" };
  { source = "rmcp-client/src/request_cancellation.rs"; line = 60; end_line = 60;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(ServiceError::Cancelled { reason: None })" };
  { source = "rmcp-client/src/request_input.rs"; line = 137; end_line = 137;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ServiceError::UnexpectedResponse)" };
  { source = "rmcp-client/src/request_input.rs"; line = 158; end_line = 158;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(ServiceError::UnexpectedResponse)" };
  { source = "rmcp-client/src/request_input.rs"; line = 196; end_line = 196;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(ServiceError::TransportClosed)" };
  { source = "rmcp-client/src/request_input.rs"; line = 258; end_line = 258;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(invalid(\"unsupported OpenAI elicitation mode\"))" };
  { source = "rmcp-client/src/request_input.rs"; line = 284; end_line = 284;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(ServiceError::UnexpectedResponse)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 385; end_line = 385;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(())" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 394; end_line = 394;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(())" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 892; end_line = 892;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(anyhow!(\"client already initializing\"))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 894; end_line = 894;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(anyhow!(\"client already initialized\"))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 895; end_line = 895;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(anyhow!(\"MCP client is shut down\"))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1248; end_line = 1251;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return \
      Err(ServiceError::McpError(rmcp::ErrorData::invalid_request( \
      \"request-scoped MCP inputs require protocol 2026-07-28\", /*data*/ \
      None, )))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1331; end_line = 1331;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1353; end_line = 1355;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!( \"MCP tool arguments must be a JSON \
      object, got {other}\" ))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1402; end_line = 1404;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!( \"MCP tool request _meta must be a JSON \
      object, got {other}\" ))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1420; end_line = 1423;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return \
      Err(ServiceError::McpError(rmcp::ErrorData::invalid_request( \
      \"request-scoped MCP inputs require protocol 2026-07-28\", /*data*/ \
      None, )))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1634; end_line = 1634;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!(\"MCP client is shut down\"))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1656; end_line = 1659;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ClientOperationError::Service( \
      rmcp::service::ServiceError::TransportClosed, ) .into())" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2181; end_line = 2181;
    kind = "Err"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2272; end_line = 2276;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ClientOperationError::Timeout { label: \
      label.to_string(), duration, } .into())" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2278; end_line = 2278;
    kind = "Err"; context = "after-close-brace"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2282; end_line = 2285;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ClientOperationError::Service( \
      rmcp::service::ServiceError::TransportClosed, ) .into())" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2305; end_line = 2305;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Err(error.into())" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2358; end_line = 2358;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2369; end_line = 2372;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ClientOperationError::Timeout { label: \
      label.to_string(), duration: timeout.unwrap_or(delay), })" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2375; end_line = 2375;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(error)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2468; end_line = 2468;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!(\"MCP client not initialized\"))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2471; end_line = 2471;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!(\"MCP client is shut down\"))" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2546; end_line = 2546;
    kind = "Err"; context = "arm"; terminator = "comma";
    text = "return Err(error)" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 515; end_line = 518;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::new( io::ErrorKind::Interrupted, \"MCP \
      client is shut down\", ))" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 795; end_line = 798;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::new( io::ErrorKind::Interrupted, \"MCP \
      stdio server is already shutting down\", ))" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 801; end_line = 801;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::other(\"missing local MCP stdio \
      process\"))" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 919; end_line = 921;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(io::Error::other( \"executor stdio server requires \
      an explicit cwd\", ))" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 92; end_line = 92;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(initialize_timeout_error(timeout, remaining))" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 113; end_line = 113;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 116; end_line = 116;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error)" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 128; end_line = 128;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(initialize_timeout_error(timeout, delay))" };
  { source = "rmcp-client/src/tool_task.rs"; line = 243; end_line = 243;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error.redact_task_http_error().into())" };
  { source = "rmcp-client/src/tool_task.rs"; line = 249; end_line = 249;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error.redact_task_http_error().into())" };
  { source = "rmcp-client/src/tool_task.rs"; line = 394; end_line = 394;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "return \
      Err(ClientOperationError::Task(TaskError(error)).into())" };
  { source = "rmcp-client/src/user_verification.rs"; line = 77; end_line = 77;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(invalid_request())" };
  { source = "rmcp-client/src/utils.rs"; line = 92; end_line = 95;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow!( \"env_vars entry `{}` uses source \
      `remote`, which requires remote MCP stdio\", remote_var.name() ))" };
  { source = "rmcp-client/tests/mcp_events.rs"; line = 47; end_line = 49;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(AuthError::Transient( \"authentication \
      unavailable\".to_string(), ))" };
  { source = "rmcp-client/tests/process_group_cleanup.rs"; line = 64; end_line = 64;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error).with_context(|| format!(\"failed to read \
      {}\", path.display()))" };
  { source = "rmcp-client/tests/stdio_descriptor_boundary.rs"; line = 75; end_line = 75;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(std::io::Error::last_os_error().into())" };
  { source = "rmcp-client/tests/stdio_message_limits.rs"; line = 48; end_line = 48;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(std::io::Error::last_os_error())" };
  { source = "rmcp-client/tests/streamable_http_oauth_store_pinning.rs"; line = 140; end_line = 143;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(keyring::Error::Invalid( \"simulated keyring read \
      failure\".to_string(), \"load\".to_string(), ))" };
  { source = "rmcp-client/tests/streamable_http_recovery.rs"; line = 86; end_line = 89;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(ExecServerError::Server { code: \
      JSON_RPC_INTERNAL_ERROR_CODE, message: \
      SIMULATED_NO_RESPONSE_MESSAGE.to_string(), })" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 409; end_line = 411;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow::anyhow!( \"streamable HTTP server exited \
      early with status {status}\" ))" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 415; end_line = 417;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(anyhow::anyhow!( \"timed out waiting for \
      streamable HTTP server to publish its bound address\" ))" };
  { source = "rmcp-client/tests/streamable_http_test_support.rs"; line = 429; end_line = 429;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "return Err(error).context(\"failed to read streamable HTTP \
      server bound address\")" };
]
