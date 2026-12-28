(*
   Completeness deepening round 49 (2026-12-25, tools line):
   body-level remaining literal-construction macro let
   bindings [let <pat> = format!(..) / vec![..] / json!(..) /
   concat!(..);] (586 occurrences over 17 of the 18 owning
   crates; see codex_body_let_literal_macro_semantics for the
   census definition, the 64,250 primary-lens total and the
   shared semantic core). This module bodies the codex-mcp 55
   occurrences (test-file 39) semantic 1:1, each occurrence a
   record of source, line, end_line, pattern_kind ([ident] /
   [mut-ident]), macro_kind ([format] / [vec] / [json] /
   [concat]), context (what immediately precedes the
   binding), terminator ([semicolon]) and binding text
   verbatim with whitespace outside string literals
   collapsed (comments dropped where collapsing would let
   them swallow code), in source order. ococ overlap: OCaml
   has no Rust literal-macro surface; registered only, no
   replacement.
*)

open Codex_body_let_literal_macro_semantics

let bodied_occurrences = 55

let all_occurrences : literal_macro_let list = [
  { source = "codex-mcp/src/auth_tests.rs"; line = 60; end_line = 63;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let claims = json!({ \"iss\": \"https://auth.openai.com/\", \
      \"session_id\": session, \"jti\": token, \"https://api.opena\
      i.com/auth\": {\"user_id\": \"user-a\", \"chatgpt_account_id\
      \": \"workspace-a\"} });" };
  { source = "codex-mcp/src/binding_tests.rs"; line = 587; end_line = 591;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected_metadata = serde_json::json!({ \"unrelated\
      \": \"retained\", \"codex/sandbox-state\": expected_state, \
      \"codex/sandbox-state-meta\": expected_state, });" };
  { source = "codex-mcp/src/client_capabilities_tests.rs"; line = 11; end_line = 17;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let app_ui = json!({ \"mimeTypes\": [ \"text/html;profile=mc\
      p-app\", \"text/x-dil;profile=mcp-app\", ], \"futureField\": \
      {\"preserved\": true}, });" };
  { source = "codex-mcp/src/client_capabilities_tests.rs"; line = 18; end_line = 18;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let form = json!({\"futureField\": {\"preserved\": true}});" };
  { source = "codex-mcp/src/codex_apps.rs"; line = 21; end_line = 21;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let prefix = format!(\"{connector_name}_\");" };
  { source = "codex-mcp/src/codex_apps/file_params.rs"; line = 100; end_line = 100;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut pending = vec![schema];" };
  { source = "codex-mcp/src/codex_apps/file_params_tests.rs"; line = 39; end_line = 41;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let meta = serde_json::json!({ \"openai/fileParams\": [\"fil\
      e\", \"input_file\", \"attachments\"] });" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 370; end_line = 370;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let owner = format!(\"Runs in environment {environment}.\");" };
  { source = "codex-mcp/src/connection_manager.rs"; line = 696; end_line = 706;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut scope = serde_json::json!([ transport, &configured_c\
      onfig.auth, runtime_auth_mode, protocol_mode.preferred_proto\
      col_version().as_str(), catalog_item_limit, &client_elicitat\
      ion_capability, client_mcp_extensions .iter() .collect::<std\
      ::collections::BTreeMap<_, _>>(), ]);" };
  { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 197; end_line = 197;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut expected = json!({\"keep\": \"caller metadata\"});" };
  { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 132; end_line = 132;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attributes = format!(\"{:?}\", slow.attributes);" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1982; end_line = 1985;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let mut tools = vec![ create_test_tool(\"server1\", \"tool1\
      \"), create_test_tool(\"server1\", \"tool2\"), ];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2010; end_line = 2014;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = vec![ create_test_tool(\"history\", \"search\"), \
      create_test_tool(\"notes\", \"read\"), create_test_tool(\"c\
      alendar\", \"list\"), ];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2053; end_line = 2056;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = vec![ create_test_tool(\"history\", \"search\"), \
      create_test_tool(\"calendar\", \"list\"), ];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2076; end_line = 2079;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = vec![ create_test_tool(\"server1\", \"duplicate_\
      tool\"), create_test_tool(\"server1\", \"duplicate_tool\"), \
      ];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2125; end_line = 2128;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = vec![ create_test_tool(server_name, &first_name)\
      , create_test_tool(server_name, &second_name), ];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2155; end_line = 2155;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = vec![create_test_tool(\"server.one\", \"tool.two\
      -three\")];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2190; end_line = 2190;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = vec![create_test_tool(\"music-studio\", \"get-st\
      rudel-guide\")];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2212; end_line = 2217;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = vec![ create_test_tool(\"basic-server\", \"looku\
      p\"), create_test_tool(\"basic_server\", \"query\"), create_\
      test_tool(\"npm:@scope/package.name\", \"lookup\"), create_t\
      est_tool(\"npm__scope_package_name\", \"lookup\"), ];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2257; end_line = 2260;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let tools = vec![ create_test_tool(\"server\", \"tool-name\"\
      ), create_test_tool(\"server\", \"tool_name\"), ];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2328; end_line = 2331;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let server1_tools = vec![ create_test_tool(\"server1\", \"to\
      ol_a\"), create_test_tool(\"server1\", \"tool_b\"), ];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2332; end_line = 2332;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let server2_tools = vec![create_test_tool(\"server2\", \"too\
      l_a\")];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3657; end_line = 3660;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "block-head"; terminator = "semicolon";
    text = "let required_servers = vec![McpServerKey::in_environment( co\
      dex_config::DEFAULT_MCP_SERVER_ENVIRONMENT_ID, server_name, \
      )];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5492; end_line = 5496;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut server_json = serde_json::json!({ \"url\": \"https:/\
      /chatgpt.com/backend-api/ps/mcp\", \"auth\": \"chatgpt\", \"\
      environment_id\": \"customer-executor\", });" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5879; end_line = 5881;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = format!( \"GitHub MCP does not support OAuth. \
      Log in by adding a personal access token (https://github.co\
      m/settings/personal-access-tokens) to your environment and c\
      onfig.toml:\\n[mcp_servers.{server_name}]\\nbearer_token_env\
      _var = CODEX_GITHUB_PERSONAL_ACCESS_TOKEN\" );" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5889; end_line = 5891;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = format!( \"The {server_name} MCP server is no\
      t logged in. Run `codex mcp login {server_name}`.\" );" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6055; end_line = 6055;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = format!(\"MCP client for `{server_name}` fail\
      ed to start: {err:#}\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6315; end_line = 6315;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = vec![create_test_tool(CODEX_APPS_MCP_SERVER_N\
      AME, \"original\")];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6316; end_line = 6316;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let updated = vec![create_test_tool(CODEX_APPS_MCP_SERVER_NA\
      ME, \"updated\")];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6362; end_line = 6365;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original = vec![ create_test_tool(CODEX_APPS_MCP_SERVER_\
      NAME, \"first\"), create_test_tool(CODEX_APPS_MCP_SERVER_NAM\
      E, \"second\"), ];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6447; end_line = 6447;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let newer = vec![create_test_tool(CODEX_APPS_MCP_SERVER_NAME\
      , \"newer\")];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6509; end_line = 6509;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let startup_tools = vec![create_test_tool(CODEX_APPS_MCP_SER\
      VER_NAME, \"startup\")];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6893; end_line = 6896;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = vec![ create_test_tool(\"docs\", \"search\"), cr\
      eate_test_tool(\"docs\", \"write\"), ];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6942; end_line = 6942;
    pattern_kind = "ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tools = vec![create_test_tool(\"docs\", \"search\")];" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7032; end_line = 7032;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let debug = format!(\"{config:?}\");" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7053; end_line = 7058;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let original_config = serde_json::json!({ \"client_id\": \"c\
      lient\", \"client_secret\": \"old-secret\", \"callback_url\"\
      : \"http://127.0.0.1:12799/callback/original\", \"callback_p\
      ort\": 12799, });" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7083; end_line = 7083;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut callback_only = serde_json::json!({});" };
  { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7096; end_line = 7096;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let missing_env_var = format!(\"CODEX_TEST_UNSET_MCP_AUTHORI\
      ZATION_{}\", std::process::id());" };
  { source = "codex-mcp/src/elicitation.rs"; line = 359; end_line = 362;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let public_request_id = format!( \"codex-mcp-elicitation-{}\
      \", NEXT_ELICITATION_REQUEST_ID.fetch_add(1, Ordering::Relax\
      ed) );" };
  { source = "codex-mcp/src/elicitation_tests.rs"; line = 445; end_line = 445;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let schema = json!({\"type\": \"object\", \"properties\": pr\
      operties});" };
  { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 39; end_line = 45;
    pattern_kind = "ident"; macro_kind = "concat";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let id_token = concat!( \"eyJhbGciOiJFUzI1NiJ9.\", \"eyJpc3M\
      iOiJodHRwczovL2lkcC5leGFtcGxlIiwic3ViIjoidXNlciIsImF1ZCI6ImF\
      jY291bnQt\", \"Y2xpZW50IiwiZXhwIjoxLCJodHRwczovL2FwaS5vcGVuY\
      WkuY29tL2F1dGgiOnsiY2hhdGdwdF91\", \"c2VyX2lkIjoidXNlciIsImN\
      oYXRncHRfYWNjb3VudF9pZCI6IndvcmtzcGFjZSJ9fQ\", \".signature\
      \", );" };
  { source = "codex-mcp/src/parent_socket_tests.rs"; line = 15; end_line = 21;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let endpoint = json!({ \"plugin_id\": \"plugin@marketplace\"\
      , \"server_name\": \"server\", \"id\": \"v1\", \"path\": \"/\
      tmp/socket\", \"pid\": 1 });" };
  { source = "codex-mcp/src/plugin_config_tests.rs"; line = 647; end_line = 651;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let server = serde_json::json!({ \"type\": \"http\", \"url\"\
      : \"https://resource.example/mcp\", \"auth\": \"ema_auth\" }\
      );" };
  { source = "codex-mcp/src/resource_client.rs"; line = 99; end_line = 99;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut params = json!({ \"name\": event_name, \"arguments\"\
      : arguments });" };
  { source = "codex-mcp/src/resource_origin.rs"; line = 344; end_line = 348;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut blocks = vec![ json!({\"type\":\"resource_link\",\"u\
      ri\":\"package://one\",\"origin_call_id\":\"spoof\"}), json!\
      ({\"type\":\"resource_link\",\"uri\":\"plugin://manifest\",\
      \"origin_call_id\":\"spoof\"}), json!({\"type\":\"resource_l\
      ink\",\"uri\":\"SKILL://example\"}), ];" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1069; end_line = 1069;
    pattern_kind = "mut-ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut plugin_source_note = format!(\"This tool is part of \
      plugin{plural} \");" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1374; end_line = 1380;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let mut scope = serde_json::json!([ requested_capabilities, \
      initialize_result.protocol_version, initialize_result.capabi\
      lities, initialize_result.instructions, initialize_result.se\
      rver_info, ]);" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1491; end_line = 1491;
    pattern_kind = "mut-ident"; macro_kind = "vec";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut tags = vec![(\"mode\", mode), (\"outcome\", outcome)\
      ];" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 1953; end_line = 1956;
    pattern_kind = "ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let app_ui = serde_json::json!({ \"mimeTypes\": [\"text/html\
      ;profile=mcp-app\"], \"futureField\": {\"preserved\": true}, \
      });" };
  { source = "codex-mcp/src/rmcp_client.rs"; line = 2070; end_line = 2081;
    pattern_kind = "mut-ident"; macro_kind = "json";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cached = serde_json::json!({ \"server_name\": CODEX_\
      APPS_MCP_SERVER_NAME, \"supports_parallel_tool_calls\": fals\
      e, \"server_origin\": null, \"tool_name\": \"capture_file_up\
      load\", \"tool_namespace\": \"codex_apps__gmail\", \"namespa\
      ce_description\": \"Mail connector\", \"tool\": expected.too\
      l, \"connector_id\": \"connector_gmail\", \"connector_name\"\
      : \"Gmail\", \"plugin_display_names\": [], });" };
  { source = "codex-mcp/src/tools.rs"; line = 190; end_line = 195;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let raw_namespace_identity = format!( \"{}\\0{}\\0{}\", name\
      space_server_identity, tool.callable_namespace, tool.connect\
      or_id.as_deref().unwrap_or_default() );" };
  { source = "codex-mcp/src/tools.rs"; line = 196; end_line = 199;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let raw_tool_identity = format!( \"{}\\0{}\\0{}\", raw_names\
      pace_identity, tool.callable_name, tool.tool.name );" };
  { source = "codex-mcp/src/tools.rs"; line = 375; end_line = 375;
    pattern_kind = "ident"; macro_kind = "format";
    context = "block-head"; terminator = "semicolon";
    text = "let model_name = format!(\"{namespace}{tool_name}\");" };
  { source = "codex-mcp/src/tools.rs"; line = 389; end_line = 389;
    pattern_kind = "ident"; macro_kind = "format";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let model_name = format!(\"{namespace}{tool_name}\");" };
  { source = "codex-mcp/src/trusted_access_tests.rs"; line = 465; end_line = 468;
    pattern_kind = "ident"; macro_kind = "json";
    context = "block-head"; terminator = "semicolon";
    text = "let active = json!({ \"program\": \"cyber\", \"state\": \"ac\
      tive\", \"grants\": [{ \"level\": \"tac1\", \"source\": \"in\
      dividual\" }] });" };
]
