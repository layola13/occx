(* Completeness deepening round 39 (2026-12-25, tools
   line): body-level plain-value early returns
   [return <expr>] (575 occurrences over the 18
   owning crates; see codex_body_value_return_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the mcp share: 198 occurrences
   (test-file 29; rmcp-client 122, codex-mcp 76) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   ([value] throughout), context (what immediately
   precedes the return), terminator ([;], match-arm
   [,] or the enclosing [}]) and return text verbatim
   with whitespace outside string literals collapsed,
   in source order.  ococ overlap: none (OCaml has no
   Rust [return] keyword surface; its early exits are
   tail expressions and exceptions); registered only,
   no replacement. *)

open Codex_body_value_return_semantics

let bodied_occurrences = 198

let all_occurrences : value_return list = [
  { source = "codex-mcp/src/agent_plugin_config.rs"; line = 488; end_line = 491;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return path .strip_prefix(r\"UNC\\\") .map(|path| \
      format!(r\"\\\\{path}\")) .unwrap_or_else(|| \
      path.to_string())" };
  { source = "codex-mcp/src/binding.rs"; line = 383; end_line = 383;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/binding.rs"; line = 395; end_line = 395;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 165; end_line = 165;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return (current, snapshot)" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 346; end_line = 346;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "codex-mcp/src/client_tool_catalog.rs"; line = 349; end_line = 349;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/codex_apps.rs"; line = 18; end_line = 18;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return value.to_string()" };
  { source = "codex-mcp/src/codex_apps.rs"; line = 25; end_line = 25;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return stripped.to_string()" };
  { source = "codex-mcp/src/codex_apps.rs"; line = 45; end_line = 45;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return stripped.to_string()" };
  { source = "codex-mcp/src/codex_apps.rs"; line = 55; end_line = 55;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return stripped.to_string()" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 31; end_line = 31;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Vec::new()" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 143; end_line = 143;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return outcome" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 146; end_line = 146;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return outcome" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 150; end_line = 150;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return outcome" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 153; end_line = 153;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return outcome" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 218; end_line = 218;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return attempt.await" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 221; end_line = 221;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return self.client().await" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1179; end_line = 1179;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return (server_key, Err(StartupOutcomeError::Cancelled))" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1459; end_line = 1459;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Vec::new()" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1487; end_line = 1487;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1568; end_line = 1568;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 1615; end_line = 1615;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/connection_manager/status.rs"; line = 45; end_line = 45;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 67; end_line = 67;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 180; end_line = 180;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 183; end_line = 183;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 476; end_line = 476;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return cached_tools" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 486; end_line = 486;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return cached_tools" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 1012; end_line = 1012;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Vec::new()" };
  { source = "codex-mcp/src/connection_pool.rs"; line = 302; end_line = 302;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return start(cancellation, /*sharing_declined*/ None).await" };
  { source = "codex-mcp/src/elicitation.rs"; line = 100; end_line = 100;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return Self::BlockToolResults" };
  { source = "codex-mcp/src/elicitation.rs"; line = 470; end_line = 470;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/elicitation.rs"; line = 524; end_line = 536;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return user_verification_elicitation::route( router, \
      tx_event, authority, server_key, \
      ElicitationRequest::UserVerification { meta, title, \
      description, challenge, }, ) .await" };
  { source = "codex-mcp/src/ema_token_source.rs"; line = 141; end_line = 141;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return self.access_token().await" };
  { source = "codex-mcp/src/event_stream.rs"; line = 123; end_line = 123;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return std::future::pending().await" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 105; end_line = 105;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return McpOAuthLoginSupport::Unsupported" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 168; end_line = 171;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ResolvedMcpOAuthScopes { scopes, source: \
      McpOAuthScopesSource::Explicit, }" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 175; end_line = 178;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ResolvedMcpOAuthScopes { scopes, source: \
      McpOAuthScopesSource::Configured, }" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 184; end_line = 187;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ResolvedMcpOAuthScopes { scopes, source: \
      McpOAuthScopesSource::Discovered, }" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 228; end_line = 234;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ( name, McpAuthStatusEntry { config: Some(config), \
      auth_state: McpAuthState::Unsupported, }, )" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 104; end_line = 104;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 108; end_line = 108;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 423; end_line = 423;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 426; end_line = 426;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 429; end_line = 429;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 437; end_line = 437;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 599; end_line = 599;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return McpServerStatusSnapshot::default()" };
  { source = "codex-mcp/src/parent_socket.rs"; line = 38; end_line = 38;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Self::from_value(value)" };
  { source = "codex-mcp/src/plugin_config.rs"; line = 280; end_line = 280;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return JsonMap::new()" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 804; end_line = 804;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return slot.wait_for_shutdown().await" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1661; end_line = 1669;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return auth .connect( server_key, &server, \
      runtime_context.local_http_client(), protocol_mode, ) \
      .await .map_err(Into::into)" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1697; end_line = 1699;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return \
      RmcpClient::new_parent_socket_client(socket.clone(), mode) \
      .await .map_err(|err| \
      StartupOutcomeError::from(anyhow!(err)))" };
  { source = "codex-mcp/src/rmcp_client/managed_client.rs"; line = 171; end_line = 171;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return (tools.tools().to_vec(), tools.shared_tool_list_meta())" };
  { source = "codex-mcp/src/rmcp_client/status.rs"; line = 11; end_line = 11;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Status::Cancelled" };
  { source = "codex-mcp/src/rmcp_client/status.rs"; line = 19; end_line = 19;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Status::Starting" };
  { source = "codex-mcp/src/runtime.rs"; line = 293; end_line = 293;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "codex-mcp/src/runtime.rs"; line = 297; end_line = 297;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "codex-mcp/src/runtime.rs"; line = 300; end_line = 300;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/runtime.rs"; line = 785; end_line = 785;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Vec::new()" };
  { source = "codex-mcp/src/runtime.rs"; line = 1186; end_line = 1186;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/runtime.rs"; line = 1210; end_line = 1210;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return HashMap::new()" };
  { source = "codex-mcp/src/runtime.rs"; line = 1473; end_line = 1478;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return match config.transport { \
      codex_config::McpServerTransportConfig::Stdio { .. } => \
      Err(format!( \"local stdio MCP server `{server_name}` \
      requires a local environment\" )), \
      codex_config::McpServerTransportConfig::StreamableHttp { \
      .. } => Ok(None), }" };
  { source = "codex-mcp/src/server.rs"; line = 175; end_line = 175;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/server.rs"; line = 183; end_line = 183;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/server.rs"; line = 439; end_line = 439;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/server.rs"; line = 470; end_line = 470;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/server.rs"; line = 473; end_line = 473;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/tool_catalog_cache.rs"; line = 138; end_line = 138;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/tool_catalog_cache.rs"; line = 181; end_line = 181;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return default_deadline" };
  { source = "codex-mcp/src/tools.rs"; line = 84; end_line = 84;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return self.catalog_link_id() == link_id" };
  { source = "codex-mcp/src/tools.rs"; line = 86; end_line = 86;
    kind = "value"; context = "block-head"; terminator = "close-brace";
    text = "return false" };
  { source = "codex-mcp/src/tools.rs"; line = 150; end_line = 150;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "codex-mcp/src/tools.rs"; line = 358; end_line = 361;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return ( namespace.to_string(), format!(\"{}{}\", \
      truncate_name(tool_name, prefix_len), suffix), )" };
  { source = "codex-mcp/src/tools.rs"; line = 377; end_line = 377;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return (namespace.to_string(), tool_name.to_string())" };
  { source = "codex-mcp/src/tools.rs"; line = 391; end_line = 391;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return (namespace, tool_name)" };
  { source = "codex-mcp/src/trusted_access.rs"; line = 171; end_line = 171;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return other" };
  { source = "rmcp-client/src/bin/test_stdio_server.rs"; line = 1254; end_line = 1254;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return std::future::pending::<()>().await" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 546; end_line = 546;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return next.run(request).await" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 554; end_line = 554;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return response" };
  { source = "rmcp-client/src/bin/test_streamable_http_server.rs"; line = 595; end_line = 595;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return response" };
  { source = "rmcp-client/src/bounded_stdio_transport.rs"; line = 75; end_line = 75;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return self.decode_pending_message()" };
  { source = "rmcp-client/src/elicitation_client_service.rs"; line = 400; end_line = 400;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return request" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 77; end_line = 81;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Self { message, stage, status, }" };
  { source = "rmcp-client/src/ema_auth_policy.rs"; line = 185; end_line = 185;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return std::fmt::Display::fmt(detail, f)" };
  { source = "rmcp-client/src/ema_auth_tests.rs"; line = 324; end_line = 324;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return rejection.clone()" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 217; end_line = 217;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return refusal" };
  { source = "rmcp-client/src/ema_http_client.rs"; line = 278; end_line = 282;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return if error.is_authentication_required() { \
      ExecServerError::AuthenticationRequired(error.to_string()) \
      } else { ExecServerError::HttpRequest(error.to_string()) }" };
  { source = "rmcp-client/src/ema_resource.rs"; line = 162; end_line = 162;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return serde_json::from_slice(response.body()).ok()" };
  { source = "rmcp-client/src/enterprise_oauth_login.rs"; line = 281; end_line = 281;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return EmaErrorDetail::from_error(&error)" };
  { source = "rmcp-client/src/executor_process_transport.rs"; line = 340; end_line = 340;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "rmcp-client/src/executor_process_transport_tests.rs"; line = 73; end_line = 73;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Poll::Pending" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 874; end_line = 876;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return self .post_message_inner(uri, message, session_id, \
      auth_token, custom_headers) .await" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 937; end_line = 941;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return delete.await.unwrap_or_else(|error| { \
      Err(StreamableHttpError::UnexpectedServerResponse( \
      format!(\"MCP initialization cleanup task failed: \
      {error}\").into(), )) })" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1111; end_line = 1111;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return (None, None)" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1208; end_line = 1208;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return HttpRejection::RpcError(error)" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1209; end_line = 1209;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return HttpRejection::UnexpectedRpc" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1388; end_line = 1388;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "rmcp-client/src/http_client_adapter.rs"; line = 1398; end_line = 1398;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "rmcp-client/src/http_client_adapter_tests.rs"; line = 518; end_line = 518;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return ResponseTemplate::new(202)" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 188; end_line = 188;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return self.inner.http_request(params).await" };
  { source = "rmcp-client/src/http_client_redirect.rs"; line = 207; end_line = 207;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return self.inner.http_request_stream(params).await" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 72; end_line = 72;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return false" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 88; end_line = 88;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return false" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 120; end_line = 120;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return legacy" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 125; end_line = 125;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 132; end_line = 132;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return false" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 143; end_line = 143;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 257; end_line = 257;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return futures::future::err(error).boxed()" };
  { source = "rmcp-client/src/local_stdio_transport.rs"; line = 293; end_line = 293;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return message" };
  { source = "rmcp-client/src/oauth.rs"; line = 276; end_line = 283;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Self::for_runtime_refresh( /*previous*/ None, \
      server_name, url, store_mode, keyring_backend_kind, ) \
      .map(|snapshot| snapshot.map(|snapshot| \
      snapshot.credentials))" };
  { source = "rmcp-client/src/oauth.rs"; line = 412; end_line = 412;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "rmcp-client/src/oauth.rs"; line = 416; end_line = 416;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return tokens.bound_issuer().is_some() && \
      tokens.has_refresh_token()" };
  { source = "rmcp-client/src/oauth.rs"; line = 1257; end_line = 1257;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 223; end_line = 225;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return self .recover_after_failed_refresh(keyring_store, \
      &mut guard, &latest, error) .await" };
  { source = "rmcp-client/src/oauth/refresh_transaction.rs"; line = 242; end_line = 244;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return self .recover_after_failed_refresh(keyring_store, \
      &mut guard, &latest, error) .await" };
  { source = "rmcp-client/src/oauth/transport.rs"; line = 136; end_line = 139;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return self .http_client .delete_session(uri, session_id, \
      auth_token, custom_headers) .await" };
  { source = "rmcp-client/src/oauth_http_client.rs"; line = 99; end_line = 101;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return self .execute_request(request, redirect_policy, \
      timeout) .await" };
  { source = "rmcp-client/src/parent_socket_windows.rs"; line = 67; end_line = 67;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Self { pid, handle: None }" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 314; end_line = 314;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return anyhow!(\"Invalid OAuth protected resource \
      metadata: {message}\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 317; end_line = 317;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return anyhow!(\"No advertised OAuth authorization server \
      published usable metadata\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 320; end_line = 320;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return anyhow!(\"Authorization server issuer mismatch\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 323; end_line = 323;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return anyhow!(\"Authorization server response missing \
      required issuer\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 325; end_line = 325;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return other.into()" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 329; end_line = 329;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return anyhow!(\"OAuth metadata discovery failed: \
      {adapter_error}\")" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 458; end_line = 458;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return CallbackOutcome::Invalid" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 461; end_line = 461;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return CallbackOutcome::Invalid" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 489; end_line = 493;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return CallbackOutcome::Success(OauthCallbackResult { \
      code, state, issuer, })" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 497; end_line = 497;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return \
      CallbackOutcome::Error(OAuthProviderError::new(error, \
      error_description))" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 564; end_line = 564;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return local_redirect_uri(server)" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 617; end_line = 617;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return local" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 620; end_line = 620;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return local" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 623; end_line = 626;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return match url.host_str() { Some(\"localhost\") | None \
      => local, Some(_) => Ipv4Addr::UNSPECIFIED.into(), }" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 980; end_line = 986;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return resolve_enterprise_authorization_manager( \
      server_url, http_client, client_secret, \
      token_endpoint_auth_method, ) .await" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1049; end_line = 1049;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return url.to_string()" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1053; end_line = 1053;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return url.to_string()" };
  { source = "rmcp-client/src/perform_oauth_login.rs"; line = 1057; end_line = 1057;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return parsed.to_string()" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 102; end_line = 102;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return self.current_cleanup_token(fallback)" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 116; end_line = 116;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return self.current_cleanup_token(token)" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 245; end_line = 245;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return SdkDeleteClaim::Untracked" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 248; end_line = 248;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return SdkDeleteClaim::AlreadyClaimed(done.clone())" };
  { source = "rmcp-client/src/recovery_handshake_cleanup.rs"; line = 255; end_line = 255;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return SdkDeleteClaim::Untracked" };
  { source = "rmcp-client/src/request_cancellation.rs"; line = 159; end_line = 161;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return scope .send(peer.clone(), request, options, \
      on_response) .await" };
  { source = "rmcp-client/src/request_input.rs"; line = 237; end_line = 237;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return standard_input(request)" };
  { source = "rmcp-client/src/request_input.rs"; line = 281; end_line = 282;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return serde_json::from_value(Value::Object(fields)) \
      .map_err(|_| ServiceError::UnexpectedResponse)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 373; end_line = 373;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return time::timeout(remaining, \
      operation).await.map_err(|_| ())" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 389; end_line = 389;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return time::timeout(remaining, \
      operation).await.map_err(|_| ())" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 602; end_line = 602;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return true" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 631; end_line = 631;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 988; end_line = 991;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return service .list_tools(params) .await \
      .map_err(ClientOperationError::from)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1109; end_line = 1109;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return service.list_resources(params).await" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1154; end_line = 1154;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return service.list_resource_templates(params).await" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1197; end_line = 1203;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return crate::request_input::read_resource( &service, \
      service.service(), params, cancellation, ) .await" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1348; end_line = 1348;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return authentication_required_result(error)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1469; end_line = 1477;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return match (follow_up_timeout, response) { (None, \
      ToolResponse::Pending(task)) => { Ok(task \
      .finish(/*timeout*/ None, shutdown, on_progress) .await \
      .map(ToolResponse::Complete)) } (_, response) => \
      Ok(Ok(response)), }" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1515; end_line = 1515;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return authentication_required_result(error)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1522; end_line = 1522;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return authentication_required_result(error)" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1726; end_line = 1726;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return cleanup.await" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 1840; end_line = 1844;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return store .load(&DefaultKeyringStore, \
      &oauth_server_name, &oauth_url) .map(|tokens| { \
      tokens.map(|tokens| ResolvedOAuthTokens { tokens, store }) \
      })" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2114; end_line = 2125;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return initial?.map_err(|source| { let status = match \
      &self.transport_recipe { TransportRecipe::StreamableHttp { \
      handshake, .. } => { handshake .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner) \
      .last_error_status } _ => None, }; HandshakeError { \
      source, status }.into() })" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2407; end_line = 2407;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2412; end_line = 2412;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2425; end_line = 2425;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "rmcp-client/src/rmcp_client.rs"; line = 2477; end_line = 2477;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return self.current_session().await" };
  { source = "rmcp-client/src/session_expiry_transport.rs"; line = 82; end_line = 82;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return self.inner.close().await" };
  { source = "rmcp-client/src/startup_error.rs"; line = 19; end_line = 19;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return handshake.status" };
  { source = "rmcp-client/src/startup_error.rs"; line = 50; end_line = 50;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return error.is_authentication_required()" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 179; end_line = 179;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return cleanup.await" };
  { source = "rmcp-client/src/stdio_server_launcher.rs"; line = 785; end_line = 785;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "rmcp-client/src/streamable_http_retry.rs"; line = 275; end_line = 275;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return false" };
  { source = "rmcp-client/src/tool_task.rs"; line = 101; end_line = 101;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return \
      request_input::complete_tool_result(result).map(ToolResponse::Complete)" };
  { source = "rmcp-client/src/tool_task.rs"; line = 152; end_line = 152;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Duration::from_millis(if ms == 0 { 100 } else { ms })" };
  { source = "rmcp-client/src/tool_task.rs"; line = 163; end_line = 163;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return remaining / 2" };
  { source = "rmcp-client/src/tool_task.rs"; line = 269; end_line = 269;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return result" };
  { source = "rmcp-client/src/tool_task.rs"; line = 387; end_line = 388;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return serde_json::from_value(Value::Object(result)) \
      .map_err(|_| anyhow::anyhow!(\"invalid MCP task tool \
      result\"))" };
  { source = "rmcp-client/src/trace_context.rs"; line = 129; end_line = 129;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return Span::none()" };
  { source = "rmcp-client/src/user_verification.rs"; line = 102; end_line = 102;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return response" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 133; end_line = 133;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return modern_discover_response(&body)" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 134; end_line = 134;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return legacy_initialize_response(&body)" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 135; end_line = 135;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return ResponseTemplate::new(202)" };
  { source = "rmcp-client/tests/mcp_2026_discovery.rs"; line = 230; end_line = 230;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return ResponseTemplate::new(200).set_body_json(response)" };
  { source = "rmcp-client/tests/mcp_2026_discovery/tool_call_session_meta_tests.rs"; line = 133; end_line = 133;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ResponseTemplate::new(404)" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 186; end_line = 192;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Box::pin(async { Ok(ElicitationResponse { action: \
      ElicitationAction::Accept, content: \
      Some(json!({\"confirmed\": true})), meta: None, }) })" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/native_verification_tests.rs"; line = 202; end_line = 208;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return Box::pin(async { Ok(ElicitationResponse { action: \
      ElicitationAction::Accept, content: \
      Some(json!({\"confirmed\": true})), meta: None, }) })" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 84; end_line = 84;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ResponseTemplate::new(400)" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 87; end_line = 93;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return result_response(&body, json!({ \"resultType\": \
      \"complete\", \"supportedVersions\": [MODERN_VERSION], \
      \"capabilities\": {\"tools\": {}, \"extensions\": \
      {(TASKS_EXTENSION_ID): {}}}, \"_meta\": \
      {\"io.modelcontextprotocol/serverInfo\": \
      {\"name\":\"mrtr-test\",\"version\":\"1.0.0\"}}, \
      \"ttlMs\": 0, \"cacheScope\": \"private\", }))" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 96; end_line = 96;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ResponseTemplate::new(202)" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 108; end_line = 108;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return result_response(&body, seed)" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 355; end_line = 355;
    kind = "value"; context = "after-close-brace"; terminator = "semicolon";
    text = "return task_status(\"cancelled\")" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 571; end_line = 571;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return json!({\"resultType\":\"complete\"})" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 593; end_line = 593;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ResponseTemplate::new(400)" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 863; end_line = 863;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return json!({\"resultType\":\"complete\"})" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 920; end_line = 920;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return status" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 972; end_line = 972;
    kind = "value"; context = "after-semicolon"; terminator = "semicolon";
    text = "return json!({\"resultType\": \"complete\"})" };
  { source = "rmcp-client/tests/mcp_2026_mrtr/tasks.rs"; line = 988; end_line = 988;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return std::future::pending().await" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 133; end_line = 133;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ResponseTemplate::new(/*s*/ 202)" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 139; end_line = 142;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return ResponseTemplate::new(/*s*/ 401).insert_header( \
      \"www-authenticate\", r#\"Bearer \
      error=\"invalid_token\"\"#, )" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 146; end_line = 146;
    kind = "value"; context = "arm"; terminator = "comma";
    text = "return ResponseTemplate::new(/*s*/ 400)" };
  { source = "rmcp-client/tests/streamable_http_oauth_startup.rs"; line = 533; end_line = 533;
    kind = "value"; context = "block-head"; terminator = "semicolon";
    text = "return \
      ResponseTemplate::new(400).set_body_string(\"invalid \
      JSON-RPC request\")" }
]
