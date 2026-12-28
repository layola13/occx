(* Completeness deepening round 86 (2026-12-26, tools
   line): body-level codex-mcp test-file [vec!] macro
   invocations -- 212 occurrences in this module
   (see codex_body_test_vec_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  Each occurrence is a record
   of source, line, end_line, element_count, form
   ([empty] / [list] / [repeat]), context, reference
   and invocation text verbatim with whitespace
   outside string literals collapsed (comments dropped
   where collapsing would let them swallow code), in
   source order.  Elements evaluate left to right
   exactly as written and the vector holds exactly
   those values in that order: a fallible element
   propagates before any later element runs, the
   repeat form clones its value the written number
   of times, and the empty form is an empty vector,
   never a defaulted expected tool list, catalog page
   or plugin path.  ococ overlap: OCaml list literals
   have no Rust [vec!] repeat / move semantics to
   reuse; registered only, no replacement.  *)

open Codex_body_test_vec_semantics

let bodied_occurrences = 212

let all_occurrences : test_vec list =
  [
    { source = "codex-mcp/src/binding_tests.rs"; line = 88;
      end_line = 88; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![tool.clone()]" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 145;
      end_line = 145; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![PathUri::from_abs_path(&config.host_cwd.join(\"tmp\
      \"))]" };
    { source = "codex-mcp/src/binding_tests.rs"; line = 274;
      end_line = 274; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![PathUri::from_abs_path(&old_root.join(\"tmp\"))]" };
    { source = "codex-mcp/src/catalog_tests.rs"; line = 57;
      end_line = 57; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"read\".to_string()]" };
    { source = "codex-mcp/src/catalog_tests.rs"; line = 58;
      end_line = 58; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"write\".to_string()]" };
    { source = "codex-mcp/src/catalog_tests.rs"; line = 393;
      end_line = 396; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ register(plugin_source(\"other-plugin@test\")), re\
      gister(plugin_source(\"plugin@test\")), ]" };
    { source = "codex-mcp/src/catalog_tests.rs"; line = 548;
      end_line = 551; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ register(plugin_source(\"beta@test\")), register(p\
      lugin_source(\"alpha@test\")), ]" };
    { source = "codex-mcp/src/catalog_tests.rs"; line = 608;
      end_line = 611; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ register(selected_plugin_source(\"selected-beta\")\
      ), register(selected_plugin_source(\"selected-alpha\")),\
       ]" };
    { source = "codex-mcp/src/catalog_tests.rs"; line = 672;
      end_line = 675; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ (\"a\", &selected_plugin_source(\"first\")), (\"b\
      \", &selected_plugin_source(\"first\")) ]" };
    { source = "codex-mcp/src/catalog_tests.rs"; line = 816;
      end_line = 820; element_count = 3;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ register(compatibility_source(\"z-first\")), regis\
      ter(compatibility_source(\"a-second\")), remove(compatib\
      ility_source(\"remove-last\")), ]" };
    { source = "codex-mcp/src/codex_apps/file_params_tests.rs"; line = 46;
      end_line = 50; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ \"file\".to_string(), \"input_file\".to_string(), \
      \"attachments\".to_string(), ]" };
    { source = "codex-mcp/src/codex_apps/file_params_tests.rs"; line = 251;
      end_line = 251; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"mime_type\".to_string(), \"file_name\".to_string(\
      )]" };
    { source = "codex-mcp/src/codex_apps/file_params_tests.rs"; line = 255;
      end_line = 255; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"mime_type\".to_string(), \"file_name\".to_string(\
      )]" };
    { source = "codex-mcp/src/codex_apps/file_params_tests.rs"; line = 257;
      end_line = 257; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"file_name\".to_string()]" };
    { source = "codex-mcp/src/codex_apps/file_params_tests.rs"; line = 258;
      end_line = 258; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"mime_type\".to_string()]" };
    { source = "codex-mcp/src/codex_apps/file_params_tests.rs"; line = 261;
      end_line = 261; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"mime_type\".to_string(), \"file_name\".to_string(\
      )]" };
    { source = "codex-mcp/src/codex_apps/file_params_tests.rs"; line = 265;
      end_line = 265; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"mime_type\".to_string(), \"file_name\".to_string(\
      )]" };
    { source = "codex-mcp/src/codex_apps/file_params_tests.rs"; line = 269;
      end_line = 269; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"file_name\".to_string()]" };
    { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 83;
      end_line = 83; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"allowed.example.com\".to_string()]" };
    { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 84;
      end_line = 84; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"blocked.example.com\".to_string()]" };
    { source = "codex-mcp/src/connection_manager/network_policy_tests.rs"; line = 151;
      end_line = 151; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"echo\")]" };
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 71;
      end_line = 71; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(fast_name, \"echo\")]" };
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 74;
      end_line = 74; element_count = 0;
      form = "empty"; context = "call-argument";
      reference = false;
      text = "vec![]" };
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 85;
      end_line = 85; element_count = 0;
      form = "empty"; context = "call-argument";
      reference = false;
      text = "vec![]" };
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 151;
      end_line = 151; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"complete\", \"echo\"), hidden]" };
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 162;
      end_line = 162; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"cach\
      ed_tool\")]" };
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 165;
      end_line = 165; element_count = 0;
      form = "empty"; context = "call-argument";
      reference = false;
      text = "vec![]" };
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 184;
      end_line = 184; element_count = 0;
      form = "empty"; context = "call-argument";
      reference = false;
      text = "vec![]" };
    { source = "codex-mcp/src/connection_manager/startup_wait_tests.rs"; line = 228;
      end_line = 228; element_count = 0;
      form = "empty"; context = "call-argument";
      reference = false;
      text = "vec![]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 386;
      end_line = 388; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ ResourceTemplate::new(\"test://{id}\", \"test-temp\
      late\"), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 404;
      end_line = 404; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![self.tool.clone()]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 662;
      end_line = 662; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![tool.clone()]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 818;
      end_line = 818; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1087;
      end_line = 1087; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![tool]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 1982;
      end_line = 1985; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ create_test_tool(\"server1\", \"tool1\"), create_t\
      est_tool(\"server1\", \"tool2\"), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2010;
      end_line = 2014; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ create_test_tool(\"history\", \"search\"), create_\
      test_tool(\"notes\", \"read\"), create_test_tool(\"calen\
      dar\", \"list\"), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2039;
      end_line = 2039; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![tool]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2053;
      end_line = 2056; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ create_test_tool(\"history\", \"search\"), create_\
      test_tool(\"calendar\", \"list\"), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2076;
      end_line = 2079; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ create_test_tool(\"server1\", \"duplicate_tool\"),\
       create_test_tool(\"server1\", \"duplicate_tool\"), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2103;
      end_line = 2103; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"codex_apps\", &tool_name)]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2125;
      end_line = 2128; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ create_test_tool(server_name, &first_name), create\
      _test_tool(server_name, &second_name), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2155;
      end_line = 2155; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![create_test_tool(\"server.one\", \"tool.two-three\"\
      )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2190;
      end_line = 2190; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![create_test_tool(\"music-studio\", \"get-strudel-gu\
      ide\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2212;
      end_line = 2217; element_count = 4;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ create_test_tool(\"basic-server\", \"lookup\"), cr\
      eate_test_tool(\"basic_server\", \"query\"), create_test\
      _tool(\"npm:@scope/package.name\", \"lookup\"), create_t\
      est_tool(\"npm__scope_package_name\", \"lookup\"), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2257;
      end_line = 2260; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ create_test_tool(\"server\", \"tool-name\"), creat\
      e_test_tool(\"server\", \"tool_name\"), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2328;
      end_line = 2331; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ create_test_tool(\"server1\", \"tool_a\"), create_\
      test_tool(\"server1\", \"tool_b\"), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2332;
      end_line = 2332; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![create_test_tool(\"server2\", \"tool_a\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2388;
      end_line = 2388; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"writ\
      e\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2442;
      end_line = 2442; element_count = 1;
      form = "list"; context = "statement";
      reference = false;
      text = "vec![\"write\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2444;
      end_line = 2444; element_count = 0;
      form = "empty"; context = "statement";
      reference = false;
      text = "vec![]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2580;
      end_line = 2580; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![template]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2628;
      end_line = 2631; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \"cal\
      endar_create_event\", )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2730;
      end_line = 2733; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \"cal\
      endar_create_event\", )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2786;
      end_line = 2789; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \"sha\
      red_cached_tool\", )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2805;
      end_line = 2811; element_count = 5;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"cli\
      ent_local_tool\"), create_test_tool(CODEX_APPS_MCP_SERVE\
      R_NAME, \"client_local_blocked\"), visible_collision, hi\
      dden_collision, app_only, ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2868;
      end_line = 2868; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"shared_cached_tool\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2876;
      end_line = 2876; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"client_local_tool\", \"collision\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 2934;
      end_line = 2934; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![McpServerKey::unscoped(\"unrelated\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3003;
      end_line = 3003; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"b_only\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3010;
      end_line = 3010; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"b_only\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3021;
      end_line = 3021; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"b_only\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3030;
      end_line = 3030; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"a_only\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3039;
      end_line = 3039; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"b_only\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3064;
      end_line = 3064; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"a_only\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3079;
      end_line = 3079; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"b_only\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3102;
      end_line = 3102; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"b_only\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3325;
      end_line = 3325; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"rmcp\", \"echo\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3370;
      end_line = 3370; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![cached_tool]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3379;
      end_line = 3382; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \"cli\
      ent_local_tool\", )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3443;
      end_line = 3443; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"shared_cached_tool\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3479;
      end_line = 3479; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"client_local_tool\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3494;
      end_line = 3494; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(apps_key.name(), \"echo\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3503;
      end_line = 3503; element_count = 0;
      form = "empty"; context = "call-argument";
      reference = false;
      text = "vec![]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3584;
      end_line = 3587; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![McpServerKey::in_environment( codex_config::DEFAULT\
      _MCP_SERVER_ENVIRONMENT_ID, \"pending-selected\", )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3657;
      end_line = 3660; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![McpServerKey::in_environment( codex_config::DEFAULT\
      _MCP_SERVER_ENVIRONMENT_ID, server_name, )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3717;
      end_line = 3717; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"optional\", \"echo\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3765;
      end_line = 3765; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"ready\", \"echo\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 3954;
      end_line = 3954; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"cached_tool\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4012;
      end_line = 4012; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"pending\", \"live_tool\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4106;
      end_line = 4106; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"server_a\", \"live_tool\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4110;
      end_line = 4110; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"server_b\", \"tool_b\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4135;
      end_line = 4138; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ McpServerKey::unscoped(\"server_a\"), McpServerKey\
      ::unscoped(\"server_b\"), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4201;
      end_line = 4201; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"cached\", \"live_tool\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4205;
      end_line = 4205; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"waiting\", \"ready_tool\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4214;
      end_line = 4214; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![McpServerKey::unscoped(\"waiting\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4240;
      end_line = 4243; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \"sha\
      red_cached_tool\", )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4245;
      end_line = 4248; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \"cli\
      ent_local_tool\", )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4255;
      end_line = 4255; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"first\", \"first_tool\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4257;
      end_line = 4257; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"second\", \"second_tool\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4340;
      end_line = 4340; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"optional\", \"ready_tool\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4345;
      end_line = 4345; element_count = 0;
      form = "empty"; context = "call-argument";
      reference = false;
      text = "vec![]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4353;
      end_line = 4353; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![McpServerKey::unscoped(\"required\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4381;
      end_line = 4381; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"rmcp\", \"echo\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4411;
      end_line = 4411; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4463;
      end_line = 4463; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4497;
      end_line = 4497; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4544;
      end_line = 4544; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"first\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4546;
      end_line = 4546; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"second\", \"lookup\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4587;
      end_line = 4587; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"driv\
      e_search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4661;
      end_line = 4661; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"ready\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4837;
      end_line = 4840; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \"cal\
      endar_create_event\", )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4902;
      end_line = 4905; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \"dri\
      ve_search\", )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4958;
      end_line = 4958; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"drive_search\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4991;
      end_line = 4991; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"drive_search\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 4998;
      end_line = 5001; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \"dri\
      ve_search\", )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5031;
      end_line = 5034; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \"cac\
      hed_drive_search\", )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5045;
      end_line = 5045; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"cached_drive_search\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5069;
      end_line = 5069; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"cached_drive_search\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5081;
      end_line = 5081; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"cached_drive_search\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5093;
      end_line = 5093; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"cached_drive_search\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5105;
      end_line = 5105; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"cached_drive_search\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5116;
      end_line = 5116; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"drive_search\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5122;
      end_line = 5125; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool( CODEX_APPS_MCP_SERVER_NAME, \"dri\
      ve_search\", )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5148;
      end_line = 5148; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"driv\
      e_search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5179;
      end_line = 5179; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"drive_search\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5186;
      end_line = 5186; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"drive_search\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5212;
      end_line = 5212; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"drive_search\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5221;
      end_line = 5221; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"drive_search\"]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 5238;
      end_line = 5238; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(server_name, \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6284;
      end_line = 6284; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"write\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6315;
      end_line = 6315; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"orig\
      inal\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6316;
      end_line = 6316; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"upda\
      ted\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6362;
      end_line = 6365; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"fir\
      st\"), create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"se\
      cond\"), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6419;
      end_line = 6419; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![tool]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6426;
      end_line = 6426; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"upda\
      ted\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6447;
      end_line = 6447; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"newe\
      r\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6492;
      end_line = 6492; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"unrelated\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6509;
      end_line = 6509; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![create_test_tool(CODEX_APPS_MCP_SERVER_NAME, \"star\
      tup\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6571;
      end_line = 6575; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![Tool::new( \"old_search\", \"old search\", Arc::new\
      (JsonObject::default()), )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6713;
      end_line = 6717; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![Tool::new( \"new_search\", \"new search\", Arc::new\
      (JsonObject::default()), )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6737;
      end_line = 6737; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"old_search\".to_string()]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6745;
      end_line = 6745; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"old_search\".to_string()]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6822;
      end_line = 6822; element_count = 0;
      form = "empty"; context = "call-argument";
      reference = false;
      text = "vec![]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6826;
      end_line = 6826; element_count = 0;
      form = "empty"; context = "call-argument";
      reference = false;
      text = "vec![]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6876;
      end_line = 6876; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6893;
      end_line = 6896; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ create_test_tool(\"docs\", \"search\"), create_tes\
      t_tool(\"docs\", \"write\"), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6916;
      end_line = 6916; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"search\".to_string()]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 6942;
      end_line = 6942; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7177;
      end_line = 7177; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7217;
      end_line = 7217; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7259;
      end_line = 7259; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7324;
      end_line = 7324; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7379;
      end_line = 7379; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7481;
      end_line = 7481; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7501;
      end_line = 7501; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7508;
      end_line = 7512; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![Tool::new( \"search\", \"search\", Arc::new(JsonObj\
      ect::default()), )]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7594;
      end_line = 7594; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"HTTPS_PROXY\".to_string().into()]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7607;
      end_line = 7607; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7625;
      end_line = 7625; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"docs\", \"search\")]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7840;
      end_line = 7843; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ create_test_tool(\"docs\", \"search\"), create_tes\
      t_tool(\"docs\", \"write\"), ]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7853;
      end_line = 7853; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"search\".to_string()]" };
    { source = "codex-mcp/src/connection_manager_tests.rs"; line = 7880;
      end_line = 7880; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"search\".to_string()]" };
    { source = "codex-mcp/src/connection_pool_tests.rs"; line = 59;
      end_line = 61; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ create_test_tool(\"test_server\", \"test\").tool, \
      ]" };
    { source = "codex-mcp/src/connection_pool_tests.rs"; line = 788;
      end_line = 788; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![create_test_tool(\"test_server\", tool_name).tool]" };
    { source = "codex-mcp/src/connection_pool_tests.rs"; line = 815;
      end_line = 815; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![create_test_tool(\"test_server\", \"refreshed\")]" };
    { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 485;
      end_line = 485; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![AppConnectorId(\"connector_example\".to_string())]" };
    { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 486;
      end_line = 486; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"alpha\".to_string()]" };
    { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 493;
      end_line = 496; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ AppConnectorId(\"connector_example\".to_string()),\
       AppConnectorId(\"connector_gmail\".to_string()), ]" };
    { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 497;
      end_line = 497; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"beta\".to_string()]" };
    { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 510;
      end_line = 510; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"alpha-plugin\".to_string(), \"beta-plugin\".to_st\
      ring()]" };
    { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 514;
      end_line = 514; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"beta-plugin\".to_string()]" };
    { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 519;
      end_line = 519; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"alpha-plugin\".to_string()]" };
    { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 561;
      end_line = 561; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"github\".to_string()]" };
    { source = "codex-mcp/src/mcp/mod_tests.rs"; line = 575;
      end_line = 575; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"Executor GitHub\".to_string()]" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 26;
      end_line = 26; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"first\"]" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 27;
      end_line = 27; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"second\"]" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 28;
      end_line = 28; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"third\"]" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 36;
      end_line = 36; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"first\", \"second\", \"third\"]" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 39;
      end_line = 39; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![None, Some(String::new()), Some(\"last\".to_string(\
      ))]" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 99;
      end_line = 99; element_count = 1;
      form = "repeat"; context = "call-argument";
      reference = false;
      text = "vec![(); MAX_MCP_CATALOG_ITEMS + 1]" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 117;
      end_line = 117; element_count = 1;
      form = "repeat"; context = "call-argument";
      reference = false;
      text = "vec![(); MAX_MCP_CATALOG_ITEMS]" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 118;
      end_line = 118; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![()]" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 208;
      end_line = 208; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"first\"]" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 209;
      end_line = 209; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"second\"]" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 210;
      end_line = 210; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"third\"]" };
    { source = "codex-mcp/src/pagination_tests.rs"; line = 224;
      end_line = 224; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![None, Some(\"second\".to_string()), Some(\"third\".\
      to_string())]" };
    { source = "codex-mcp/src/parent_socket_tests.rs"; line = 54;
      end_line = 54; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![original.clone()]" };
    { source = "codex-mcp/src/parent_socket_tests.rs"; line = 57;
      end_line = 57; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![original.clone()]" };
    { source = "codex-mcp/src/parent_socket_tests.rs"; line = 59;
      end_line = 59; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![plugin(\"plugin@other\", config.clone())]" };
    { source = "codex-mcp/src/parent_socket_tests.rs"; line = 67;
      end_line = 67; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![plugin(\"plugin@marketplace\", old)]" };
    { source = "codex-mcp/src/parent_socket_tests.rs"; line = 71;
      end_line = 71; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![original, shadow]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 56;
      end_line = 60; element_count = 1;
      form = "list"; context = "call-argument";
      reference = true;
      text = "vec![format!( \"{}:{}\", plugin_root.display(), plugin_d\
      ata_root.display() )]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 98;
      end_line = 101; element_count = 2;
      form = "list"; context = "call-argument";
      reference = true;
      text = "vec![ format!(\"{}/server.py\", plugin_root.display()), \
      format!(\"{}/state.json\", plugin_data_root.display()), \
      ]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 154;
      end_line = 161; element_count = 6;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ \"contained\", \"data-slash\", \"headers\", \"loop\
      back\", \"redundant-separator\", \"root-slash\" ]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 225;
      end_line = 225; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"valid\"]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 254;
      end_line = 254; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"mcpServers\", \"sibling\"]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 344;
      end_line = 344; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"configured\"]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 455;
      end_line = 455; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"valid\"]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 497;
      end_line = 497; element_count = 1;
      form = "list"; context = "call-argument";
      reference = true;
      text = "vec![format!(\"{}/../opaque\", plugin_root.display())]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 663;
      end_line = 666; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![PluginMcpServerParseError { name: \"enterprise\".to\
      _string(), message: \"plugin MCP declarations cannot sel\
      ect ema_auth; configure enterprise authentication in hos\
      t policy\".to_string(), }]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 700;
      end_line = 709; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ McpServerEnvVar::Config { name: \"EXECUTOR_TOKEN\"\
      .to_string(), source: Some(\"remote\".to_string()), }, M\
      cpServerEnvVar::Config { name: \"OTHER_TOKEN\".to_string\
      (), source: Some(\"remote\".to_string()), }, ]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 804;
      end_line = 809; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![PluginMcpServerParseError { name: \"demo\".to_strin\
      g(), message: format!( \"cwd `../outside` must remain wi\
      thin plugin root `{plugin_root_uri}`\" ), }]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 828;
      end_line = 833; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![PluginMcpServerParseError { name: \"demo\".to_strin\
      g(), message: \"env_vars entry `TOKEN` cannot use source\
       `local` in an executor-owned plugin\" .to_string(), }]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 869;
      end_line = 873; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![PluginMcpServerParseError { name: \"headers\".to_st\
      ring(), message: \"`env_http_headers` requires executor-\
      side environment resolution for an executor-owned HTTP M\
      CP\" .to_string(), }]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 957;
      end_line = 963; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ McpServerEnvVar::Name(\"TOKEN\".to_string()), McpS\
      erverEnvVar::Config { name: \"OTHER\".to_string(), sourc\
      e: Some(\"local\".to_string()), }, ]" };
    { source = "codex-mcp/src/plugin_config_tests.rs"; line = 985;
      end_line = 989; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![PluginMcpServerParseError { name: \"demo\".to_strin\
      g(), message: \"env_vars entry `TOKEN` cannot use source\
       `remote` in a local environment\" .to_string(), }]" };
    { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 22;
      end_line = 22; element_count = 0;
      form = "empty"; context = "call-argument";
      reference = false;
      text = "vec![]" };
    { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 23;
      end_line = 23; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"Alpha\"]" };
    { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 26;
      end_line = 26; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"Alpha\"]" };
    { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 31;
      end_line = 31; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"Alpha\", \"Beta\"]" };
    { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 50;
      end_line = 50; element_count = 1;
      form = "list"; context = "array-element";
      reference = false;
      text = "vec![exact_name.clone()]" };
    { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 51;
      end_line = 51; element_count = 1;
      form = "list"; context = "array-element";
      reference = false;
      text = "vec![format!(\"{exact_name}a\")]" };
    { source = "codex-mcp/src/rmcp_client/provenance_tests.rs"; line = 52;
      end_line = 52; element_count = 1;
      form = "list"; context = "array-element";
      reference = false;
      text = "vec![\"界\".repeat(MAX_PLUGIN_PROVENANCE_BYTES)]" };
    { source = "codex-mcp/src/server_tests.rs"; line = 31;
      end_line = 31; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![(\"PATH\".to_string(), std::env::var_os(\"PATH\"))]" };
    { source = "codex-mcp/src/server_tests.rs"; line = 42;
      end_line = 42; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![(\"PATH\".to_string(), std::env::var_os(\"PATH\"))]" };
    { source = "codex-mcp/src/server_tests.rs"; line = 48;
      end_line = 54; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ ( \"NODE_REPL_AUTH_TOKEN\".to_string(), std::env::\
      var_os(\"NODE_REPL_AUTH_TOKEN\"), ), (\"PATH\".to_string\
      (), std::env::var_os(\"PATH\")), ]" };
    { source = "codex-mcp/src/server_tests.rs"; line = 176;
      end_line = 176; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![(\"PATH\".to_string(), std::env::var_os(\"PATH\"))]" };
    { source = "codex-mcp/src/trusted_access_tests.rs"; line = 86;
      end_line = 86; element_count = 1;
      form = "list"; context = "closure-body";
      reference = false;
      text = "vec![self.response.clone()]" };
    { source = "codex-mcp/src/trusted_access_tests.rs"; line = 227;
      end_line = 247; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![HttpRequestParams { method: \"GET\".to_string(), ur\
      l: \"https://chatgpt.com/backend-api/accounts/verified_a\
      ccess\".to_string(), headers: vec![ HttpHeader { name: \
      \"authorization\".to_string(), value: \"Bearer Access To\
      ken\".to_string(), value_env_var: None, }, HttpHeader { \
      name: \"chatgpt-account-id\".to_string(), value: \"accou\
      nt_id\".to_string(), value_env_var: None, }, ], body: No\
      ne, timeout_ms: Some(2_500), redirect_policy: HttpRedire\
      ctPolicy::Stop, request_id: \"trusted-access-status\".to\
      _string(), stream_response: true, }]" };
    { source = "codex-mcp/src/trusted_access_tests.rs"; line = 230;
      end_line = 241; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ HttpHeader { name: \"authorization\".to_string(), \
      value: \"Bearer Access Token\".to_string(), value_env_va\
      r: None, }, HttpHeader { name: \"chatgpt-account-id\".to\
      _string(), value: \"account_id\".to_string(), value_env_\
      var: None, }, ]" };
    { source = "codex-mcp/src/trusted_access_tests.rs"; line = 423;
      end_line = 426; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ vec![b' '; MAX_VERIFIED_ACCESS_RESPONSE_BYTES], va\
      lid_response, ]" };
    { source = "codex-mcp/src/trusted_access_tests.rs"; line = 424;
      end_line = 424; element_count = 1;
      form = "repeat"; context = "array-element";
      reference = false;
      text = "vec![b' '; MAX_VERIFIED_ACCESS_RESPONSE_BYTES]" };
  ]
