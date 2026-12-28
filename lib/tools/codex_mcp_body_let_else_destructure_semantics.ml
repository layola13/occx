(*
   Completeness deepening round 48 (2026-12-25, tools line):
   body-level remaining let-else bindings [let <pat> = <expr>
   else { <diverge> };] with constructor, struct, slice or
   tuple patterns (336 occurrences over 14 of the 18 owning
   crates, closing the let-else lens; see
   codex_body_let_else_destructure_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core). This module bodies the codex-mcp 66
   occurrences (test-file 48) semantic 1:1, each occurrence a
   record of source, line, end_line, pattern_kind ([ctor] /
   [struct] / [slice] / [tuple]), divergence_kind (the else
   block's first statement head), context (what immediately
   precedes the binding), terminator ([semicolon]) and binding
   text verbatim with whitespace outside string literals
   collapsed (comments dropped where collapsing would let them
   swallow code), in source order. ococ overlap: OCaml has no
   Rust let-else surface; registered only, no replacement.
*)

open Codex_body_let_else_destructure_semantics

let bodied_occurrences = 66

let all_occurrences : let_else_destructure list = [
  { source = "codex-mcp/src/binding.rs"; line = 386; end_line = 396;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let codex_config::McpServerTransportConfig::StreamableHtt\
      p { url, http_headers, env_http_headers, bearer_token_env_var: \
      None, http_headers_helper: None, http_headers_helper_env_vars: \
      None, } = &config.transport else { return false; };" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 261; end_line = 263;
    pattern_kind = "struct"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpPermissionSource::Environment { sandbox, .. } = ol\
      d_call.permission_source() else { anyhow::bail!(\"expected the \
      old call to keep its environment permissions\"); };" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 277; end_line = 279;
    pattern_kind = "struct"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpPermissionSource::Thread { host_cwd, .. } = new_ca\
      ll.permission_source() else { anyhow::bail!(\"expected thread \
      permissions\"); };" };
  { source = "codex-mcp/src/catalog.rs"; line = 479; end_line = 481;
    pattern_kind = "ctor"; divergence_kind = "continue";
    context = "block-head"; terminator = "semicolon";
    text = "let CatalogAction::Register(registration) = action else { \
      continue; };" };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 264; end_line = 266;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::StreamableHttp { url, .. } \
      = &mut config.transport else { panic!(\"expected HTTP server\"\
      ); };" };
  { source = "codex-mcp/src/connection_manager/tool_catalog.rs"; line = 757; end_line = 759;
    pattern_kind = "ctor"; divergence_kind = "continue";
    context = "block-head"; terminator = "semicolon";
    text = "let BindingCatalogRevision::Ready(revision) = revision el\
      se { continue; };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 736; end_line = 740;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let std::task::Poll::Ready(Err(error)) = futures::poll!(&\
      mut borrow) else { panic!( \"expected the early borrow to expi\
      re while startup and publication were still pending\" ); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1336; end_line = 1338;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let serde_json::Value::Object(map) = value else { panic!(\
      \"elicitation metadata must be an object\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1529; end_line = 1531;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(request) = event.expect(\
      \"user-input event\").msg else { panic!(\"expected MCP user-in\
      put elicitation\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1554; end_line = 1556;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let codex_protocol::mcp::RequestId::String(request_id) = \
      request.id else { panic!(\"expected Codex-owned string request \
      ID\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1821; end_line = 1824;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(request_a) = rx_event.re\
      cv().await.expect(\"request A\").msg else { panic!(\"expected \
      elicitation request\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1826; end_line = 1829;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(request_b) = rx_event.re\
      cv().await.expect(\"request B\").msg else { panic!(\"expected \
      elicitation request\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1831; end_line = 1837;
    pattern_kind = "tuple"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ( codex_protocol::mcp::RequestId::String(request_a_id\
      ), codex_protocol::mcp::RequestId::String(request_b_id), ) = (\
      request_a.id, request_b.id) else { panic!(\"expected Codex-own\
      ed string request IDs\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1921; end_line = 1925;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(cancelled_request) = rx_\
      event.recv().await.expect(\"cancelled request event\").msg els\
      e { panic!(\"expected elicitation request\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1927; end_line = 1931;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(pending_request) = rx_ev\
      ent.recv().await.expect(\"pending request event\").msg else { \
      panic!(\"expected elicitation request\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1932; end_line = 1938;
    pattern_kind = "tuple"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ( codex_protocol::mcp::RequestId::String(cancelled_id\
      ), codex_protocol::mcp::RequestId::String(pending_id), ) = (ca\
      ncelled_request.id, pending_request.id) else { panic!(\"expect\
      ed Codex-owned string request IDs\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3267; end_line = 3273;
    pattern_kind = "struct"; divergence_kind = "unreachable";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::StreamableHttp { http_heade\
      rs_helper, .. } = &mut config.transport else { unreachable!(\"\
      expected HTTP transport\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5620; end_line = 5622;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let StartupOutcomeError::Failed { error, .. } = error els\
      e { panic!(\"{case}: executor-owned authentication must fail r\
      ather than be cancelled\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5808; end_line = 5810;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let StartupOutcomeError::Failed { error, .. } = error els\
      e { panic!(\"local stdio MCP startup should fail rather than b\
      e cancelled\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7439; end_line = 7443;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(request) = events.try_re\
      cv().expect(\"user-input event\").msg else { panic!(\"expected \
      MCP elicitation\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7444; end_line = 7446;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let codex_protocol::mcp::RequestId::String(request_id) = \
      request.id else { panic!(\"expected Codex-owned string request \
      ID\"); };" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7585; end_line = 7591;
    pattern_kind = "struct"; divergence_kind = "unreachable";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::StreamableHttp { http_heade\
      rs_helper, .. } = &mut server.transport else { unreachable!() \
      };" };
  { source = "codex-mcp/src/connection_pool_tests.rs"; line = 382; end_line = 384;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ConnectionSharing::Shared(lease) = &first.connection_\
      sharing else { panic!(\"expected shared lease\") };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 44; end_line = 46;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(first_request) = events.\
      recv().await.unwrap().msg else { panic!(\"request must precede \
      abandonment\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 48; end_line = 52;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(sibling_request) = repla\
      cement_events.recv().await.unwrap().msg else { panic!(\"expect\
      ed sibling request\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 67; end_line = 69;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationAbandoned(abandoned) = events.re\
      cv().await.unwrap().msg else { panic!(\"expected abandonment\"\
      ); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 78; end_line = 80;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ProtocolRequestId::String(id) = first_request.id else \
      { panic!(\"generated token\") };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 91; end_line = 93;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ProtocolRequestId::String(id) = sibling_request.id el\
      se { panic!(\"generated token\") };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 135; end_line = 137;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(request) = events.recv()\
      .await.unwrap().msg else { panic!(\"bounded request must publi\
      sh after capacity becomes available\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 138; end_line = 140;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ProtocolRequestId::String(id) = request.id else { pan\
      ic!(\"expected generated token\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 208; end_line = 210;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(published) = events.recv\
      ().await.unwrap().msg else { panic!(\"expected published reque\
      st\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 211; end_line = 213;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ProtocolRequestId::String(id) = &published.id else { \
      panic!(\"expected generated token\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 243; end_line = 245;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationAbandoned(abandoned) = events.re\
      cv().await.unwrap().msg else { panic!(\"close must wait for th\
      e winning remover to enqueue abandonment\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 285; end_line = 287;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(published) = events.recv\
      ().await.unwrap().msg else { panic!(\"expected request\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 290; end_line = 292;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationAbandoned(abandoned) = events.tr\
      y_recv().unwrap().msg else { panic!(\"close must enqueue aband\
      onment before returning\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 327; end_line = 329;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationAbandoned(abandoned) = events.tr\
      y_recv().unwrap().msg else { panic!(\"failed oneshot delivery \
      must abandon the published request\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 547; end_line = 549;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(request) = event.msg els\
      e { panic!(\"expected MCP elicitation\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 551; end_line = 553;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ProtocolRequestId::String(request_id) = request.id el\
      se { panic!(\"expected Codex-owned string request ID\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 939; end_line = 941;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::ElicitationRequest(request) = event.msg els\
      e { panic!(\"expected typed elicitation\"); };" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 952; end_line = 954;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ProtocolRequestId::String(id) = request.id else { pan\
      ic!(\"expected routed request id\"); };" };
  { source = "codex-mcp/src/mcp/auth.rs"; line = 128; end_line = 137;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let McpServerTransportConfig::StreamableHttp { url, beare\
      r_token_env_var, http_headers, env_http_headers, .. } = transp\
      ort else { return None; };" };
  { source = "codex-mcp/src/mcp/mod.rs"; line = 422; end_line = 424;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let McpServerTransportConfig::StreamableHttp { url, .. } \
      = transport else { return false; };" };
  { source = "codex-mcp/src/parent_socket.rs"; line = 60; end_line = 62;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let McpServerSource::Plugin(plugin) = registration.source\
      () else { return None; };" };
  { source = "codex-mcp/src/parent_socket.rs"; line = 64; end_line = 66;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { env: Some(env), .. \
      } = &config.transport else { return None; };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 51; end_line = 53;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { args, .. } = &outco\
      me.servers[\"demo\"].transport else { panic!(\"expected stdio \
      transport\"); };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 93; end_line = 95;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { args, env, cwd, .. \
      } = &local.transport else { panic!(\"expected stdio transport\
      \"); };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 119; end_line = 121;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::StreamableHttp { http_heade\
      rs, .. } = &remote.transport else { panic!(\"expected HTTP tra\
      nsport\"); };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 163; end_line = 167;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { command, cwd, .. } \
      = &outcome.servers[\"contained\"].transport else { panic!(\"ex\
      pected stdio transport\"); };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 173; end_line = 177;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { command, .. } = &ou\
      tcome.servers[\"redundant-separator\"].transport else { panic!\
      (\"expected stdio transport\"); };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 186; end_line = 189;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { cwd, .. } = &outcom\
      e.servers[server_name].transport else { panic!(\"expected stdi\
      o transport\"); };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 195; end_line = 199;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let McpServerTransportConfig::StreamableHttp { http_heade\
      rs, .. } = &outcome.servers[\"headers\"].transport else { pani\
      c!(\"expected HTTP transport\"); };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 347; end_line = 350;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { env, .. } = &outcom\
      e.servers[\"configured\"].transport else { panic!(\"expected s\
      tdio transport\"); };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 389; end_line = 392;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { env, cwd, .. } = &o\
      utcome.servers[\"demo\"].transport else { panic!(\"expected st\
      dio transport\"); };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 493; end_line = 496;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { args, env, .. } = &\
      outcome.servers[\"demo\"].transport else { panic!(\"expected s\
      tdio transport\"); };" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 605; end_line = 611;
    pattern_kind = "struct"; divergence_kind = "unreachable";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::StreamableHttp { http_heade\
      rs_helper, .. } = &mut expected_helper.transport else { unreac\
      hable!(\"expected HTTP transport\"); };" };
  { source = "codex-mcp/src/resource_client.rs"; line = 375; end_line = 377;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ServerResult::CustomResult(result) = result else { re\
      turn Err(anyhow!(\"events/list returned an unexpected MCP resu\
      lt\")); };" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 91; end_line = 93;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let TurnItem::McpToolCall(item) = &event.item else { retu\
      rn; };" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 379; end_line = 381;
    pattern_kind = "ctor"; divergence_kind = "unreachable";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let EventMsg::McpToolCallEnd(event) = &mut mismatch else \
      { unreachable!() };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1359; end_line = 1366;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let codex_config::McpServerTransportConfig::StreamableHtt\
      p { url, http_headers_helper: Some(helper), .. } = &config.tra\
      nsport else { return Ok(client); };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1935; end_line = 1937;
    pattern_kind = "struct"; divergence_kind = "unreachable";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { cwd, .. } = &mut re\
      mote_stdio.transport else { unreachable!(\"stdio helper should \
      build stdio transport\"); };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1951; end_line = 1957;
    pattern_kind = "struct"; divergence_kind = "unreachable";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::StreamableHttp { http_heade\
      rs_helper, .. } = &mut remote_http_with_helper.transport else \
      { unreachable!(\"HTTP helper should build streamable HTTP tran\
      sport\"); };" };
  { source = "codex-mcp/src/runtime.rs"; line = 1997; end_line = 1999;
    pattern_kind = "struct"; divergence_kind = "unreachable";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { cwd, .. } = &mut re\
      mote_stdio.transport else { unreachable!(\"stdio helper should \
      build stdio transport\"); };" };
  { source = "codex-mcp/src/server.rs"; line = 137; end_line = 139;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { env, .. } = &self.c\
      onfig.transport else { return None; };" };
  { source = "codex-mcp/src/server.rs"; line = 168; end_line = 176;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let McpServerTransportConfig::StreamableHttp { bearer_tok\
      en_env_var, http_headers, env_http_headers, .. } = &config.tra\
      nsport else { return false; };" };
  { source = "codex-mcp/src/server.rs"; line = 472; end_line = 474;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let McpServerTransportConfig::StreamableHttp { url, .. } \
      = &self.transport else { return false; };" };
  { source = "codex-mcp/src/tool_catalog_cache.rs"; line = 438; end_line = 447;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let McpServerTransportConfig::Stdio { command, args, env, \
      env_vars, cwd, } = &config.transport else { return None; };" };
]
