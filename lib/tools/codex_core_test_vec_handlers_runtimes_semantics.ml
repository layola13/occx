(* Completeness deepening round 86 (2026-12-26, tools
   line): body-level core handlers/runtimes test-file [vec!] macro
   invocations -- 110 occurrences in this module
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

let bodied_occurrences = 110

let all_occurrences : test_vec list =
  [
    { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 251;
      end_line = 251; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"apply_patch\".to_string(), patch.to_string()]" };
    { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 326;
      end_line = 326; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![expected_outside]" };
    { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 356;
      end_line = 359; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ FileSystemSandboxEntry::new(cwd.clone().into(), Fi\
      leSystemAccessMode::Write), FileSystemSandboxEntry::new(\
      file_path.clone().into(), FileSystemAccessMode::Read), ]" };
    { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 393;
      end_line = 398; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![FileSystemSandboxEntry::new( PathUri::parse(\"file:\
      ///C:/outside\") .expect(\"outside parent\") .into(), Fi\
      leSystemAccessMode::Write, )]" };
    { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 91;
      end_line = 91; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![json!({\"type\": \"text\", \"text\": fields.to_stri\
      ng()})]" };
    { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 105;
      end_line = 107; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![DynamicToolCallOutputContentItem::InputText { text:\
       fields.to_string() }]" };
    { source = "core/src/tools/handlers/mcp_resource_spec_tests.rs"; line = 11;
      end_line = 11; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(tool)]" };
    { source = "core/src/tools/handlers/mcp_resource_spec_tests.rs"; line = 118;
      end_line = 118; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"server\".to_string(), \"uri\".to_string()]" };
    { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 31;
      end_line = 31; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![resource(\"memo://id\", \"memo\")]" };
    { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 52;
      end_line = 52; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![resource(\"memo://b-1\", \"b-1\")]" };
    { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 56;
      end_line = 56; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![resource(\"memo://a-1\", \"a-1\"), resource(\"memo:\
      //a-2\", \"a-2\")]" };
    { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 76;
      end_line = 80; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ \"memo://a-1\".to_string(), \"memo://a-2\".to_stri\
      ng(), \"memo://b-1\".to_string() ]" };
    { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 151;
      end_line = 151; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![template(\"memo://beta/{id}\", \"beta\")]" };
    { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 155;
      end_line = 155; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![template(\"memo://alpha/{id}\", \"alpha\")]" };
    { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 161;
      end_line = 165; element_count = 3;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ McpServerKey::unscoped(\"shared\"), McpServerKey::\
      in_environment(\"env-a\", \"docs\"), McpServerKey::in_en\
      vironment(\"env-b\", \"docs\"), ]" };
    { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 205;
      end_line = 210; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ResourceContents::TextResourceContents { uri: \"ski\
      ll://large/SKILL.md\".to_string(), mime_type: Some(\"tex\
      t/markdown\".to_string()), text: \"x\".repeat(16_000), m\
      eta: None, }]" };
    { source = "core/src/tools/handlers/mcp_search_tests.rs"; line = 158;
      end_line = 158; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\" Calendar plugin \".to_string(), \" \".to_string(\
      )]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1383;
      end_line = 1383; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ResolvedUserInput::text(\"inspect this repo\".to_st\
      ring())]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1457;
      end_line = 1457; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ResolvedUserInput::text(\"inspect this repo\".to_st\
      ring())]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1597;
      end_line = 1597; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"/root\", \"/root/worker\"]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1629;
      end_line = 1629; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ResolvedUserInput::text(\"research\".to_string())]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1647;
      end_line = 1647; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ResolvedUserInput::text(\"build\".to_string())]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2839;
      end_line = 2839; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![agent_id]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2856;
      end_line = 2869; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![RolloutItem::ResponseItem( ResponseItem::Message { \
      status: None, encrypted_content: None, id: None, role: \
      \"user\".to_string(), content: vec![ContentItem::InputTe\
      xt { text: \"materialized\".to_string(), }], phase: None\
      , internal_chat_message_metadata_passthrough: None, } .i\
      nto(), )]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2862;
      end_line = 2864; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ContentItem::InputText { text: \"materialized\".to_\
      string(), }]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3398;
      end_line = 3398; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![owned.thread_id]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4174;
      end_line = 4174; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![agent_id]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4274;
      end_line = 4274; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ResolvedUserInput::text(\"inspect this repo\".to_st\
      ring())]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4339;
      end_line = 4339; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ResolvedUserInput::text(\"inspect this repo\".to_st\
      ring())]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4796;
      end_line = 4796; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"thread_tools\".into()]" };
    { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4803;
      end_line = 4803; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"user_message\".into()]" };
    { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 39;
      end_line = 43; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ FileSystemSandboxEntry::new(root.join(\"secrets\")\
      .into(), FileSystemAccessMode::Deny), write.clone(), Fil\
      eSystemSandboxEntry::new(root.join(\"readonly\").into(),\
       FileSystemAccessMode::Read), ]" };
    { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 47;
      end_line = 47; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![write]" };
    { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 61;
      end_line = 64; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ FileSystemSandboxEntry::new(root.clone().into(), F\
      ileSystemAccessMode::Write), FileSystemSandboxEntry::new\
      (root.join(\"secrets\").into(), FileSystemAccessMode::De\
      ny), ]" };
    { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 69;
      end_line = 72; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![FileSystemSandboxEntry::new( root.join(\"secrets/to\
      ken.txt\").into(), access, )]" };
    { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 85;
      end_line = 90; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![FileSystemSandboxEntry::new( FileSystemPath::GlobPa\
      ttern { pattern: \"**/secrets\".to_string(), }, FileSyst\
      emAccessMode::Write, )]" };
    { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 199;
      end_line = 199; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ToolSuggestDisabledTool::connector(\"connector_cale\
      ndar\")]" };
    { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 228;
      end_line = 228; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ToolSuggestDisabledTool::plugin(\"slack@openai-cura\
      ted\")]" };
    { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 274;
      end_line = 277; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ToolSuggestDiscoverable { kind: ToolSuggestDiscover\
      ableType::Plugin, id: \"sample@openai-curated\".to_strin\
      g(), }]" };
    { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 278;
      end_line = 281; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ ToolSuggestDisabledTool::connector(\"connector_cal\
      endar\"), ToolSuggestDisabledTool::plugin(\"slack@openai\
      -curated\"), ]" };
    { source = "core/src/tools/handlers/request_user_input_spec_tests.rs"; line = 76;
      end_line = 79; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ \"label\".to_string(), \"description\".to_string()\
      , ]" };
    { source = "core/src/tools/handlers/request_user_input_spec_tests.rs"; line = 95;
      end_line = 100; element_count = 4;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ \"id\".to_string(), \"header\".to_string(), \"ques\
      tion\".to_string(), \"options\".to_string(), ]" };
    { source = "core/src/tools/handlers/request_user_input_spec_tests.rs"; line = 109;
      end_line = 109; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"questions\".to_string()]" };
    { source = "core/src/tools/handlers/request_user_input_spec_tests.rs"; line = 119;
      end_line = 129; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![RequestUserInputQuestion { id: \"confirm\".to_strin\
      g(), header: \"Confirm\".to_string(), question: \"Procee\
      d?\".to_string(), is_other: false, is_secret: false, opt\
      ions: Some(vec![RequestUserInputQuestionOption { label: \
      \"Yes (Recommended)\".to_string(), description: \"Contin\
      ue.\".to_string(), }]), }]" };
    { source = "core/src/tools/handlers/request_user_input_spec_tests.rs"; line = 125;
      end_line = 128; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![RequestUserInputQuestionOption { label: \"Yes (Reco\
      mmended)\".to_string(), description: \"Continue.\".to_st\
      ring(), }]" };
    { source = "core/src/tools/handlers/request_user_input_spec_tests.rs"; line = 135;
      end_line = 138; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![RequestUserInputQuestion { is_other: true, ..args.q\
      uestions[0].clone() }]" };
    { source = "core/src/tools/handlers/request_user_input_spec_tests.rs"; line = 146;
      end_line = 153; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![RequestUserInputQuestion { id: \"confirm\".to_strin\
      g(), header: \"Confirm\".to_string(), question: \"Procee\
      d?\".to_string(), is_other: false, is_secret: false, opt\
      ions: None, }]" };
    { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 77;
      end_line = 77; element_count = 0;
      form = "empty"; context = "field";
      reference = false;
      text = "vec![]" };
    { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 78;
      end_line = 78; element_count = 0;
      form = "empty"; context = "field";
      reference = false;
      text = "vec![]" };
    { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 79;
      end_line = 79; element_count = 0;
      form = "empty"; context = "field";
      reference = false;
      text = "vec![]" };
    { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 81;
      end_line = 81; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"assistant: Pick one\\nassistant: A: A\\nuser: A\\\
      n\".to_owned()]" };
    { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 85;
      end_line = 85; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"assistant: Pick one\\nuser: A\\nuser: B\\n\".to_o\
      wned()]" };
    { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 89;
      end_line = 89; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"Host notice: some verified user answers are unava\
      ilable within the evidence budget. Do not treat the rema\
      ining answers as complete authorization for an action.\\\
      n\".to_owned()]" };
    { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 110;
      end_line = 110; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ModeKind::Default]" };
    { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 164;
      end_line = 164; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![answer.clone()]" };
    { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 233;
      end_line = 233; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ModeKind::Plan]" };
    { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 95;
      end_line = 95; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"cmd\".to_string()]" };
    { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 168;
      end_line = 168; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"session_id\".to_string()]" };
    { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 202;
      end_line = 213; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(ResponsesApiToo\
      l { name: \"request_permissions\".to_string(), descripti\
      on: \"Request additional filesystem or network permissio\
      ns from the user and wait for the client to grant a subs\
      et of the requested permission profile. `environment_id`\
       is required when more than one environment is attached.\
       Relative filesystem paths resolve against the selected \
      environment cwd. Granted permissions apply automatically\
       to later shell-like commands in the current turn, or fo\
      r the rest of the session if the client approves them at\
       session scope.\".to_string(), strict: false, defer_load\
      ing: None, parameters: JsonSchema::object( properties, S\
      ome(vec![\"permissions\".to_string()]), Some(false.into(\
      )) ), output_schema: None, })]" };
    { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 209;
      end_line = 209; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"permissions\".to_string()]" };
    { source = "core/src/tools/handlers/test_sync_spec.rs"; line = 45;
      end_line = 45; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"id\".to_string(), \"participants\".to_string()]" };
    { source = "core/src/tools/handlers/test_sync_spec_tests.rs"; line = 43;
      end_line = 43; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"id\".to_string(), \"participants\".to_string()]" };
    { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 22;
      end_line = 22; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![info.entry.to_loadable_spec()]" };
    { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 23;
      end_line = 23; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![info]" };
    { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 420;
      end_line = 422; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ PathUri::parse(\"file:///C:/workspace/granted\").e\
      xpect(\"valid Windows grant\"), ]" };
    { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 438;
      end_line = 438; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![cwd.clone()]" };
    { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 439;
      end_line = 439; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![cwd]" };
    { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 858;
      end_line = 858; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![(\"shell_snapshot_mode\", expected_mode.to_string()\
      )]" };
    { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 89;
      end_line = 89; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![path.clone()]" };
    { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 107;
      end_line = 107; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![path]" };
    { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 126;
      end_line = 126; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![PathUri::from_abs_path(&path)]" };
    { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 159;
      end_line = 159; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![path_uri.clone()]" };
    { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 198;
      end_line = 198; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![PathUri::from_abs_path(&path)]" };
    { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 219;
      end_line = 219; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![path.clone()]" };
    { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 229;
      end_line = 229; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![PathUri::from_abs_path(&path)]" };
    { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 301;
      end_line = 301; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![PathUri::from_abs_path(&path)]" };
    { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 355;
      end_line = 355; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![cwd]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 104;
      end_line = 108; element_count = 3;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ \"/bin/sh\".into(), \"-c\".into(), r#\"printf '%s'\
       \"${CODEX_NETWORK_PROXY_CREDENTIAL_BROKER_ACTIVE:-unset\
      }\"\"#.into(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 203;
      end_line = 203; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"ok\".to_string()]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 303;
      end_line = 303; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"/package/codex-path\"]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 326;
      end_line = 326; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"/package/codex-path\"]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 377;
      end_line = 381; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      echo hello\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 405;
      end_line = 409; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      echo 'hello'\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 430;
      end_line = 434; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/zsh\".to_string(), \"-lc\".to_string(), \"e\
      cho hello\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 458;
      end_line = 462; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      echo hello\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 486;
      end_line = 492; element_count = 5;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printf '%s %s' \\\"$0\\\" \\\"$1\\\"\".to_string(), \"ar\
      g0\".to_string(), \"arg1\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 525;
      end_line = 531; element_count = 5;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/zsh\".to_string(), flag.to_string(), \"prin\
      tf '%s %s' \\\"$0\\\" \\\"$1\\\"\".to_string(), \"arg0\"\
      .to_string(), \"arg1\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 566;
      end_line = 570; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printf '%s|%s' \\\"$TEST_ENV_SNAPSHOT\\\" \\\"${SNAPSHOT\
      _ONLY-unset}\\\"\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 605;
      end_line = 610; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printf '%s|%s|%s' \\\"$CODEX_THREAD_ID\\\" \\\"$CODEX_TO\
      OL_CALL_ID\\\" \\\"$CODEX_VERSION\\\"\" .to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 651;
      end_line = 655; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printenv CODEX_PERMISSION_PROFILE\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 689;
      end_line = 693; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), fo\
      rmat!(\"printenv {key}\"), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 723;
      end_line = 727; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printenv CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS\".to_st\
      ring(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 778;
      end_line = 782; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printf '%s' \\\"${CODEX_PLUGIN_METRICS_OUTPUT-unset}\\\"\
      \".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 826;
      end_line = 831; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printf '%s\\\\n%s\\\\n%s\\\\n%s' \\\"$PIP_PROXY\\\" \\\"\
      $HTTP_PROXY\\\" \\\"$http_proxy\\\" \\\"$GIT_SSH_COMMAND\
      \\\"\" .to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 878;
      end_line = 882; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ path.to_string(), \"-c\".to_string(), \"exec /bin/\
      sh -c 'printf %s \\\"$GH_TOKEN\\\"'\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 950;
      end_line = 956; element_count = 5;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-c\".to_string(), \"c\
      orp_auth \\\"$1\\\"\".to_string(), \"brokered-shell\".to\
      _string(), \"github.example.com\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1198;
      end_line = 1204; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ bash_posix_path.clone(), \"-c\".to_string(), forma\
      t!( \"'{bash_posix_path}' -ic 'printf \\\"%s|%s\\\" \\\"\
      $OPENAI_API_KEY\\\" \\\"${{ENV-unset}}\\\"'\" ), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1245;
      end_line = 1249; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-c\".to_string(), \"p\
      rintf '%s' \\\"$ENV\\\"\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1322;
      end_line = 1326; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ renamed_zsh.display().to_string(), \"-lc\".to_stri\
      ng(), \"printf '%s\\\\n%s' \\\"$OPENAI_API_KEY\\\" \\\"$\
      ZDOTDIR\\\"\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1370;
      end_line = 1376; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ system_startup_zsh.display().to_string(), \"-c\".t\
      o_string(), format!( \"set +x\\nprintf '%s\\\\n%s\\\\n%s\
      \\\\n%s\\\\n%s\\\\n' \\\"${{OPENAI_API_KEY-unset}}\\\" \
      \\\"${{AUTH_HEADER-unset}}\\\" \\\"${{{SNAPSHOT_BROKERED\
      _VALUE_ENV_PREFIX}AUTH_HEADER-unset}}\\\" \\\"${{{SNAPSH\
      OT_BROKERED_VALUE_ENV_PREFIX}OPENAI_API_KEY-unset}}\\\" \
      \\\"${{{SNAPSHOT_BROKERED_UNSET_ENV_PREFIX}OPENAI_API_KE\
      Y-unset}}\\\"\\nenv -0\" ), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1473;
      end_line = 1477; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), fo\
      rmat!(\"printf '%s' \\\"${PROXY_GIT_SSH_COMMAND_ENV_KEY}\
      \\\"\"), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1515;
      end_line = 1519; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), fo\
      rmat!(\"printf '%s' \\\"${PROXY_GIT_SSH_COMMAND_ENV_KEY}\
      \\\"\"), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1556;
      end_line = 1562; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), fo\
      rmat!( \"if [ \\\"${{{PROXY_GIT_SSH_COMMAND_ENV_KEY}+x}}\
      \\\" = x ]; then printf 'set'; else printf 'unset'; fi\"\
       ), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1592;
      end_line = 1596; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printf '%s' \\\"$HTTP_PROXY\\\"\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1635;
      end_line = 1643; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), fo\
      rmat!( \"if [ \\\"${{PIP_PROXY+x}}\\\" = x ]; then print\
      f 'pip:%s\\\\n' \\\"$PIP_PROXY\\\"; else printf 'pip:uns\
      et\\\\n'; fi; \\\n             printf 'http:%s\\\\n' \\\
      \"$HTTP_PROXY\\\"; \\\n             if [ \\\"${{{PROXY_A\
      CTIVE_ENV_KEY}+x}}\\\" = x ]; then printf 'active:%s' \\\
      \"${PROXY_ACTIVE_ENV_KEY}\\\"; else printf 'active:unset\
      '; fi\" ), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1681;
      end_line = 1685; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printf '%s' \\\"$PATH\\\"\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1714;
      end_line = 1718; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printf '%s' \\\"$PATH\\\"\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1780;
      end_line = 1784; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printf '%s' \\\"$PATH\\\"\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1823;
      end_line = 1827; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printf '%s' \\\"$OPENAI_API_KEY\\\"\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1875;
      end_line = 1879; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      if [ \\\"${CODEX_TEST_UNSET_OVERRIDE+x}\\\" = x ]; then \
      printf 'set:%s' \\\"$CODEX_TEST_UNSET_OVERRIDE\\\"; else\
       printf 'unset'; fi\".to_string(), ]" };
  ]
