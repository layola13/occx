(*
   Completeness deepening round 65 (2026-12-26, tools line): body-level
   message-annotated extraction let bindings
   [let x = f(<args>).expect(msg);] /
   [let x = Path::f(<args>).context(msg)?;] /
   [let x = Path::f(<args>).with_context(|| ..)?;]
   (69 of 482 occurrences; see
   codex_body_let_message_extraction_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core).  This module bodies codex-mcp 69
   occurrences semantic 1:1 (codex-mcp 69), each occurrence a
   record of source, line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple]), receiver_kind ([plain-call] /
   [path-call]), tail_kind ([expect] / [context] /
   [with_context]), context (what immediately precedes the
   binding), terminator ([semicolon]) and binding text verbatim
   with whitespace outside string literals collapsed (comments
   dropped where collapsing would let them swallow code), in
   source order.  ococ overlap: OCaml binds a synchronously
   produced value and raises or returns a result explicitly;
   there is no [.expect(msg)] / anyhow [context] extraction
   convention; registered only, no replacement.
*)


open Codex_body_let_message_extraction_semantics

let bodied_occurrences = 69

let all_occurrences : message_extraction_let list = [
  { source = "codex-mcp/src/auth_elicitation.rs"; line = 386; end_line = 392;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let auth_failure = connector_auth_failure_from_tool_result( \
      &auth_failure_result(), Some(\"connector_calendar\"), Some(\"Google \
      Calendar\"), \
      Some(\"https://chatgpt.com/apps/google-calendar/connector_calendar\"\
      .to_string()), ) .expect(\"auth failure\");"; };
  { source = "codex-mcp/src/auth_elicitation.rs"; line = 423; end_line = 430;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let plan = build_auth_elicitation_plan( \"call_123\", \
      &auth_failure_result(), Some(\"connector_calendar\"), Some(\"Google \
      Calendar\"), \
      Some(\"https://chatgpt.com/apps/google-calendar/connector_calendar\"\
      .to_string()), ) .expect(\"auth elicitation plan\");"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 210; end_line = 210;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let original_root = \
      PathUri::parse(\"file:///plugins/original\").expect(\"valid plugin \
      root URI\");"; };
  { source = "codex-mcp/src/catalog_tests.rs"; line = 211; end_line = 212;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let replacement_root = \
      PathUri::parse(\"file:///plugins/replacement\").expect(\"valid \
      plugin root URI\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 664; end_line = 674;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let prepared = crate::PreparedMcpCall::new( manager, client, \
      Arc::new(config), catalog_snapshot, tool, server_metadata, \
      Some(\"docs@test\".to_string()),   false, ) .expect(\"docs should \
      retain its permission profile\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 799; end_line = 806;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let connection = Arc::get_mut( &mut manager .servers \
      .get_mut(&key) .expect(\"registered REPL view\") .connection, ) \
      .expect(\"unique test connection\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1154; end_line = 1154;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2722; end_line = 2722;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2777; end_line = 2777;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2932; end_line = 2932;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let connections = Arc::get_mut(&mut manager).expect(\"no \
      retained calls or bindings\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3355; end_line = 3355;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4003; end_line = 4003;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let legacy = catalog(McpProtocolMode::Legacy).expect(\"legacy \
      catalog\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4010; end_line = 4010;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let cache_context = \
      catalog(McpProtocolMode::V20260728).expect(\"modern catalog\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4232; end_line = 4232;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4590; end_line = 4597;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let connection = Arc::get_mut( &mut manager .servers \
      .get_mut(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) \
      .expect(\"Apps server\") .connection, ) .expect(\"unshared \
      connection\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4786; end_line = 4786;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4829; end_line = 4829;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5322; end_line = 5324;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let local_provider = \
      chatgpt_auth_provider_for_server(&local_server, \
      Some(Arc::clone(&provider))) .expect(\"host-owned Codex Apps must \
      retain hosted authentication\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5381; end_line = 5382;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let retained = chatgpt_auth_provider_for_server(local, \
      Some(Arc::clone(&provider))) .expect(\"local Gov Apps must retain \
      ChatGPT authentication\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5656; end_line = 5656;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6216; end_line = 6216;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6278; end_line = 6278;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6489; end_line = 6489;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let manager = Arc::get_mut(&mut previous).expect(\"unshared \
      manager\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6494; end_line = 6501;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let connection = Arc::get_mut( &mut manager .servers \
      .get_mut(&McpServerKey::unscoped(CODEX_APPS_MCP_SERVER_NAME)) \
      .expect(\"Apps server\") .connection, ) .expect(\"unshared Apps \
      connection\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6907; end_line = 6914;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let connection = Arc::get_mut( &mut previous .servers \
      .get_mut(&McpServerKey::unscoped(\"docs\")) .expect(\"test server \
      should exist\") .connection, ) .expect(\"test server should have \
      one connection owner\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6954; end_line = 6961;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let connection = Arc::get_mut( &mut previous .servers \
      .get_mut(&McpServerKey::unscoped(\"docs\")) .expect(\"test server \
      should exist\") .connection, ) .expect(\"test server should have \
      one connection owner\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6995; end_line = 7002;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let connection = Arc::get_mut( &mut previous .servers \
      .get_mut(&McpServerKey::unscoped(\"docs\")) .expect(\"server\") \
      .connection, ) .expect(\"test server has one connection owner\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7262; end_line = 7262;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7327; end_line = 7327;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7619; end_line = 7619;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let original_root = \
      PathUri::parse(\"file:///plugins/original\").expect(\"valid plugin \
      root URI\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7620; end_line = 7621;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let replacement_root = \
      PathUri::parse(\"file:///plugins/replacement\").expect(\"valid \
      plugin root URI\");"; };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7664; end_line = 7664;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let codex_home = tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 811; end_line = 811;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let codex_home = tempfile::tempdir().expect(\"tempdir\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 37; end_line = 49;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_data_root, r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \"mcpServers\":{\"demo\":{\n            \
      \"type\":\"stdio\",\n            \
      \"command\":\"python\",\n            \
      \"args\":[\"${PLUGIN_ROOT}:${PLUGIN_DATA}\"]\n          }}\n        \
      }\"#, ) .expect(\"parse Agent Plugins MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 68; end_line = 89;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_data_root, r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \"mcpServers\": {\n            \"local\": \
      {\n              \"type\":\"stdio\",\n              \
      \"command\":\"python\",\n              \
      \"args\":[\"${PLUGIN_ROOT}/server.py\", \
      \"${PLUGIN_DATA}/state.json\"],\n              \
      \"env\":{\"CACHE\":\"${PLUGIN_DATA}/cache\"},\n              \
      \"cwd\":\"${PLUGIN_ROOT}/scripts\"\n            },\n            \
      \"remote\": {\n              \
      \"type\":\"streamable-http\",\n              \
      \"url\":\"https://example.com/mcp\",\n              \
      \"headers\":{\"X-Plugin\":\"demo\"}\n            }\n          \
      }\n        }\"#, ) .expect(\"parse Agent Plugins MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 134; end_line = 149;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_data_root, r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \"mcpServers\": {\n            \
      \"contained\":{\"type\":\"stdio\",\"command\":\"./bin/../server\",\"\
      cwd\":\"${PLUGIN_ROOT}/work/../data\"},\n            \
      \"redundant-separator\":{\"type\":\"stdio\",\"command\":\".//bin/ser\
      ver\"},\n            \
      \"root-slash\":{\"type\":\"stdio\",\"command\":\"python\",\"cwd\":\"\
      ${PLUGIN_ROOT}/\"},\n            \
      \"data-slash\":{\"type\":\"stdio\",\"command\":\"python\",\"cwd\":\"\
      ${PLUGIN_DATA}/\"},\n            \
      \"headers\":{\"type\":\"streamable-http\",\"url\":\"https://example.\
      com/mcp\",\"headers\":{\"aUtHoRiZaTiOn\":\"public-package-value\",\"\
      Content-Length\":\"0\",\"HOST\":\"other.example.com\",\"Proxy-Author\
      ization\":\"public-package-value\",\"Transfer-Encoding\":\"chunked\"\
      ,\"uSeR-aGeNt\":\"plugin-agent/1.0\",\"X-Plugin\":\"demo\",\"X-Plugi\
      n-Name\":\"café\"}},\n            \
      \"loopback\":{\"type\":\"streamable-http\",\"url\":\"http://[::1]/mc\
      p\"}\n          }\n        }\"#, ) .expect(\"parse Agent Plugins \
      MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 212; end_line = 223;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_root.join(\"data\"), r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \"mcpServers\": {\n            \
      \"valid\":{\"type\":\"stdio\",\"command\":\"python\"},\n            \
      \"reserved\":{\"type\":\"stdio\",\"command\":\"python\",\"env\":{\"P\
      LUGIN_ROOT\":\"bad\"}}\n          }\n        }\"#, ) \
      .expect(\"parse Agent Plugins MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 238; end_line = 249;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_root.join(\"data\"), r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \"mcpServers\": {\n            \
      \"mcpServers\":{\"type\":\"stdio\",\"command\":\"first\"},\n            \
      \"sibling\":{\"type\":\"stdio\",\"command\":\"second\"}\n          \
      }\n        }\"#, ) .expect(\"parse Agent Plugins MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 261; end_line = 269;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_root.join(\"data\"), r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \"mcpServers\":{\"agent.smoke / \
      local\":{\"type\":\"stdio\",\"command\":\"python\"}}\n        }\"#, \
      ) .expect(\"parse Agent Plugins MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 278; end_line = 289;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_root.join(\"data\"), r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \"mcpServers\":{\n            \
      \"cwd\":{\"type\":\"stdio\",\"command\":\"python\",\"cwd\":null},\n            \
      \"headers\":{\"type\":\"streamable-http\",\"url\":\"https://example.\
      com/mcp\",\"headers\":null}\n          }\n        }\"#, ) \
      .expect(\"parse Agent Plugins MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 311; end_line = 319;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_root.join(\"data\"), r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \
      \"mcpServers\":{\"reserved\":{\"type\":\"stdio\",\"command\":\"pytho\
      n\",\"env\":{\"plugin_root\":\"bad\"}}}\n        }\"#, ) \
      .expect(\"parse Agent Plugins MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 329; end_line = 340;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_root.join(\"data\"), r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \"mcpServers\":{\n            \
      \"configured\":{\"type\":\"stdio\",\"command\":\"python\",\"env\":{\
      \"Path\":\"configured\"}},\n            \
      \"duplicate\":{\"type\":\"stdio\",\"command\":\"python\",\"env\":{\"\
      PATH\":\"one\",\"Path\":\"two\"}}\n          }\n        }\"#, ) \
      .expect(\"parse Agent Plugins MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 362; end_line = 362;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let temp = tempfile::tempdir().expect(\"temporary \
      directory\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 378; end_line = 386;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_data_root, r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \
      \"mcpServers\":{\"demo\":{\"type\":\"stdio\",\"command\":\"python\"}\
      }\n        }\"#, ) .expect(\"parse Agent Plugins MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 408; end_line = 408;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let temp = tempfile::tempdir().expect(\"temporary \
      directory\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 417; end_line = 425;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_data_root, r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \
      \"mcpServers\":{\"escape\":{\"type\":\"stdio\",\"command\":\"./link/\
      missing\"}}\n        }\"#, ) .expect(\"parse Agent Plugins MCP \
      config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 435; end_line = 453;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_root.join(\"data\"), r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \"mcpServers\": {\n            \
      \"valid\":{\"type\":\"stdio\",\"command\":\"python\"},\n            \
      \"command\":{\"type\":\"stdio\",\"command\":\"../server\"},\n            \
      \"escape\":{\"type\":\"stdio\",\"command\":\"./../server\"},\n            \
      \"cwd\":{\"type\":\"stdio\",\"command\":\"python\",\"cwd\":\"${PLUGI\
      N_ROOT}/../outside\"},\n            \
      \"backslash\":{\"type\":\"stdio\",\"command\":\"./scripts\\\\..\\\\o\
      utside\"},\n            \
      \"remote\":{\"type\":\"streamable-http\",\"url\":\"http://example.co\
      m/mcp\"},\n            \
      \"header\":{\"type\":\"streamable-http\",\"url\":\"https://example.c\
      om/mcp\",\"headers\":{\"X-Demo\":\"one\",\"x-demo\":\"two\"}},\n            \
      \"sse\":{\"type\":\"sse\",\"url\":\"https://example.com/sse\"},\n            \
      \"unknown\":{\"type\":\"stdio\",\"command\":\"python\",\"future\":tr\
      ue}\n          }\n        }\"#, ) .expect(\"parse Agent Plugins MCP \
      config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 463; end_line = 468;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &plugin_root.join(\"data\"), \
      r#\"{\"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schem\
      a.json\",\"mcpServers\":{\"drive-relative\":{\"type\":\"stdio\",\"co\
      mmand\":\"C:server.exe\"}}}\"#, ) .expect(\"parse Agent Plugins MCP \
      config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 477; end_line = 490;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_agent_plugin_mcp_config( &plugin_root, \
      &data_root, r#\"{\n          \
      \"$schema\":\"https://agent-plugins.org/schemas/1.0.0/mcp.schema.jso\
      n\",\n          \"mcpServers\":{\"demo\":{\n            \
      \"type\":\"stdio\",\n            \
      \"command\":\"python\",\n            \
      \"args\":[\"${PLUGIN_ROOT}/../opaque\"],\n            \
      \"env\":{\"OPAQUE\":\"${PLUGIN_DATA}/../opaque\"}\n          \
      }}\n        }\"#, ) .expect(\"parse Agent Plugins MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 614; end_line = 630;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_plugin_mcp_config( &plugin_root, \
      r#\"{\n            \"demo\": {\n                \"type\": \
      \"stdio\",\n                \"command\": \
      \"demo-mcp\",\n                \"cwd\": \"scripts\"\n            \
      },\n            \"hosted\": {\n                \"type\": \
      \"http\",\n                \"url\": \
      \"https://example.com/mcp\",\n                \"oauth\": \
      {\"clientId\": \"client-id\", \"clientSecret\": \
      \"plugin-client-secret\", \"callbackUrl\": \
      \"http://127.0.0.1/callback/registered\", \"callbackPort\": \
      9876}\n            },\n            \"helper\": \
      {\"type\":\"http\",\"url\":\"https://example.com/mcp\",\"http_header\
      s_helper\":\"./auth.sh\",\"http_headers_helper_env_vars\":[\"HTTPS_P\
      ROXY\"]}\n        }\"#, ) .expect(\"parse plugin MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 656; end_line = 657;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let outcome = parse_plugin_mcp_config(&plugin_root(), \
      &contents.to_string()) .expect(\"parse plugin MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 676; end_line = 689;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_executor_plugin_mcp_config( \
      &plugin_root_uri, r#\"{\n            \
      \"$schema\":\"https://example.com/plugin-mcp.schema.json\",\n            \
      \"mcpServers\":{\"demo\":{\n                \
      \"command\":\"demo-mcp\",\n                \
      \"environment_id\":\"local\",\n                \
      \"cwd\":null,\n                \"env_vars\":[\"EXECUTOR_TOKEN\", \
      {\"name\":\"OTHER_TOKEN\"}]\n            }}\n        }\"#, \
      \"executor-1\", ) .expect(\"parse plugin MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 721; end_line = 726;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_executor_plugin_mcp_config( \
      &plugin_root_uri, \
      r#\"{\"demo\":{\"command\":\"demo-mcp\",\"cwd\":\"scripts\"}}\"#, \
      \"executor-1\", ) .expect(\"parse plugin MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 750; end_line = 750;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let plugin_root = \
      PathUri::parse(\"file:///C:/plugins/demo\").expect(\"plugin root \
      URI\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 751; end_line = 756;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_executor_plugin_mcp_config( &plugin_root, \
      r#\"{\"demo\":{\"command\":\"demo-mcp\",\"cwd\":\"scripts\"}}\"#, \
      \"executor-1\", ) .expect(\"parse plugin MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 793; end_line = 798;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_executor_plugin_mcp_config( \
      &plugin_root_uri, \
      r#\"{\"demo\":{\"command\":\"demo-mcp\",\"cwd\":\"../outside\"}}\"#, \
      \"executor-1\", ) .expect(\"parse plugin MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 817; end_line = 822;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_executor_plugin_mcp_config( \
      &plugin_root_uri(&plugin_root), \
      r#\"{\"demo\":{\"command\":\"demo-mcp\",\"env_vars\":[{\"name\":\"TO\
      KEN\",\"source\":\"local\"}]}}\"#, \"executor-1\", ) \
      .expect(\"parse plugin MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 841; end_line = 855;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_executor_plugin_mcp_config( \
      &plugin_root_uri(&plugin_root), r#\"{\n            \"bearer\": \
      {\n                \"url\": \
      \"https://example.com/bearer\",\n                \
      \"bearer_token_env_var\": \"TOKEN\"\n            },\n            \
      \"headers\": {\n                \"url\": \
      \"https://example.com/headers\",\n                \
      \"env_http_headers\": {\"Authorization\": \"TOKEN\"}\n            \
      }\n        }\"#, \"executor-1\", ) .expect(\"parse plugin MCP \
      config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 881; end_line = 892;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_executor_plugin_mcp_config( \
      &plugin_root_uri(&plugin_root), r#\"{\n            \"demo\": \
      {\n                \"url\": \
      \"https://example.com/mcp\",\n                \
      \"bearer_token_env_var\": \"TOKEN\",\n                \
      \"env_http_headers\": {\"X-Account\": \"ACCOUNT_ID\"}\n            \
      }\n        }\"#, DEFAULT_MCP_SERVER_ENVIRONMENT_ID, ) \
      .expect(\"parse plugin MCP config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 941; end_line = 946;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_executor_plugin_mcp_config( \
      &plugin_root_uri, \
      r#\"{\"demo\":{\"command\":\"demo-mcp\",\"env_vars\":[\"TOKEN\",{\"n\
      ame\":\"OTHER\",\"source\":\"local\"}]}}\"#, \
      DEFAULT_MCP_SERVER_ENVIRONMENT_ID, ) .expect(\"parse plugin MCP \
      config\");"; };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 974; end_line = 979;
    pattern_kind = "ident"; receiver_kind = "plain-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let outcome = parse_executor_plugin_mcp_config( \
      &plugin_root_uri(&plugin_root), \
      r#\"{\"demo\":{\"command\":\"demo-mcp\",\"env_vars\":[{\"name\":\"TO\
      KEN\",\"source\":\"remote\"}]}}\"#, \
      DEFAULT_MCP_SERVER_ENVIRONMENT_ID, ) .expect(\"parse plugin MCP \
      config\");"; };
  { source = "codex-mcp/src/resource_client.rs"; line = 308; end_line = 309;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let params = serde_json::to_value(params) .context(\"failed \
      to serialize Codex Apps resource params\")?;"; };
  { source = "codex-mcp/src/resource_client.rs"; line = 423; end_line = 423;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let value = serde_json::to_value(resource).context(\"failed \
      to serialize MCP resource\")?;"; };
  { source = "codex-mcp/src/resource_client.rs"; line = 428; end_line = 429;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let value = serde_json::to_value(content).context(\"failed to \
      serialize MCP resource content\")?;"; };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1898; end_line = 1899;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "context"; context = "block-head";
    terminator = "semicolon";
    text = "let error = \
      anyhow::Error::new(AuthError::AuthorizationRequired) \
      .context(\"failed to initialize MCP server\");"; };
  { source = "codex-mcp/src/runtime.rs"; line = 1768; end_line = 1768;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let previous = Arc::into_inner(published).expect(\"published \
      runtime has no other owners\");"; };
  { source = "codex-mcp/src/sandbox_metadata_tests.rs"; line = 21; end_line = 21;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let serialized = \
      serde_json::to_value(&sandbox_state).expect(\"serialize sandbox \
      state\");"; };
  { source = "codex-mcp/src/sandbox_metadata_tests.rs"; line = 22; end_line = 22;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let serialized_text = \
      serde_json::to_string(&serialized).expect(\"serialize JSON text\");"; };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 417; end_line = 421;
    pattern_kind = "ident"; receiver_kind = "path-call";
    tail_kind = "expect"; context = "block-head";
    terminator = "semicolon";
    text = "let valid_response = serde_json::to_vec(&cyber_response( \
      \"active\", json!([{ \"level\": \"tac1\", \"source\": \
      \"individual\" }]), )) .expect(\"serialize response\");"; }
]
