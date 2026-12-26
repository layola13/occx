(* Completeness deepening round 86 (2026-12-26, tools
   line): body-level core top-level test-file [vec!] macro
   invocations -- 137 occurrences in this module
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

let bodied_occurrences = 137

let all_occurrences : test_vec list =
  [
    { source = "core/src/tools/approvals_tests.rs"; line = 146;
      end_line = 146; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"npm\".to_string(), \"install\".to_string()]" };
    { source = "core/src/tools/approvals_tests.rs"; line = 172;
      end_line = 172; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"npm\", \"install\"]" };
    { source = "core/src/tools/approvals_tests.rs"; line = 283;
      end_line = 283; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"curl\".into(), \"https://example.com\".into()]" };
    { source = "core/src/tools/approvals_tests.rs"; line = 292;
      end_line = 292; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"network-access\".into(), \"https://example.com:44\
      3\".into()]" };
    { source = "core/src/tools/context_tests.rs"; line = 54;
      end_line = 57; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![serde_json::json!({ \"type\": \"text\", \"text\": \
      \"ignored\", })]" };
    { source = "core/src/tools/context_tests.rs"; line = 93;
      end_line = 96; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![serde_json::json!({ \"type\": \"text\", \"text\": \
      \"done\", })]" };
    { source = "core/src/tools/context_tests.rs"; line = 122;
      end_line = 129; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ FunctionCallOutputContentItem::InputText { text: \
      \"Wall time: 1.2500 seconds\\nOutput:\".to_string(), }, \
      FunctionCallOutputContentItem::InputText { text: \"done\
      \".to_string(), }, ]" };
    { source = "core/src/tools/context_tests.rs"; line = 166;
      end_line = 169; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![serde_json::json!({ \"type\": \"text\", \"text\": \
      \"Additional details\", })]" };
    { source = "core/src/tools/context_tests.rs"; line = 214;
      end_line = 217; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ json!({\"type\": \"text\", \"text\": r#\"{ \"chang\
      ed\": true }\"#}), json!({\"type\": \"text\", \"text\": \
      \"Additional details\"}), ]" };
    { source = "core/src/tools/context_tests.rs"; line = 247;
      end_line = 247; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![link.clone()]" };
    { source = "core/src/tools/context_tests.rs"; line = 281;
      end_line = 285; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![serde_json::json!({ \"type\": \"image\", \"mimeType\
      \": \"image/png\", \"data\": \"AAA\", })]" };
    { source = "core/src/tools/context_tests.rs"; line = 311;
      end_line = 321; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ FunctionCallOutputContentItem::InputText { text: \
      \"Wall time: 0.5000 seconds\\nOutput:\".to_string(), }, \
      FunctionCallOutputContentItem::InputImage { image: Image\
      Reference::Inline { image_url: Arc::from(image_url) }, d\
      etail: Some(DEFAULT_IMAGE_DETAIL), }, ]" };
    { source = "core/src/tools/context_tests.rs"; line = 342;
      end_line = 345; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![serde_json::json!({ \"type\": \"text\", \"text\": \
      \"ignored\", })]" };
    { source = "core/src/tools/context_tests.rs"; line = 393;
      end_line = 406; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ FunctionCallOutputContentItem::InputText { text: \
      \"line 1\".to_string(), }, FunctionCallOutputContentItem\
      ::InputImage { image: ImageReference::Inline { image_url\
      : Arc::from(\"data:image/png;base64,AAA\"), }, detail: S\
      ome(DEFAULT_IMAGE_DETAIL), }, FunctionCallOutputContentI\
      tem::InputText { text: \"line 2\".to_string(), }, ]" };
    { source = "core/src/tools/context_tests.rs"; line = 415;
      end_line = 428; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ FunctionCallOutputContentItem::InputText { text: \
      \"line 1\".to_string(), }, FunctionCallOutputContentItem\
      ::InputImage { image: ImageReference::Inline { image_url\
      : Arc::from(\"data:image/png;base64,AAA\"), }, detail: S\
      ome(DEFAULT_IMAGE_DETAIL), }, FunctionCallOutputContentI\
      tem::InputText { text: \"line 2\".to_string(), }, ]" };
    { source = "core/src/tools/context_tests.rs"; line = 447;
      end_line = 458; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![LoadableToolSpec::Function(codex_tools::ResponsesAp\
      iTool { name: \"create_event\".to_string(), description:\
       String::new(), strict: false, defer_loading: Some(true)\
      , parameters: codex_tools::JsonSchema::object( Default::\
      default(), None, None, ), output_schema: None, })]" };
    { source = "core/src/tools/context_tests.rs"; line = 474;
      end_line = 484; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![json!({ \"type\": \"function\", \"name\": \"create_\
      event\", \"description\": \"\", \"strict\": false, \"def\
      er_loading\": true, \"parameters\": { \"type\": \"object\
      \", \"properties\": {} } })]" };
    { source = "core/src/tools/context_tests.rs"; line = 494;
      end_line = 496; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![FunctionCallOutputContentItem::InputText { text: \"\
      preview\".to_string(), }]" };
    { source = "core/src/tools/hosted_spec_tests.rs"; line = 17;
      end_line = 17; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"example.com\".to_string()]" };
    { source = "core/src/tools/hosted_spec_tests.rs"; line = 34;
      end_line = 34; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"example.com\".to_string()]" };
    { source = "core/src/tools/hosted_spec_tests.rs"; line = 44;
      end_line = 44; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"text\".to_string(), \"image\".to_string()]" };
    { source = "core/src/tools/network_approval_tests.rs"; line = 469;
      end_line = 488; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ HostApprovalKey { environment_id: \"local\".to_str\
      ing(), host: \"example.com\".to_string(), protocol: \"ht\
      tp\", port: 80, }, HostApprovalKey { environment_id: \"l\
      ocal\".to_string(), host: \"example.com\".to_string(), p\
      rotocol: \"https\", port: 443, }, HostApprovalKey { envi\
      ronment_id: \"local\".to_string(), host: \"example.com\"\
      .to_string(), protocol: \"https\", port: 8443, }, ]" };
    { source = "core/src/tools/network_approval_tests.rs"; line = 790;
      end_line = 790; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"curl\".to_string(), \"https://example.com\".to_st\
      ring()]" };
    { source = "core/src/tools/network_approval_tests.rs"; line = 813;
      end_line = 813; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"curl\".to_string(), \"https://example.com\".to_st\
      ring()]" };
    { source = "core/src/tools/parallel_observation_tests.rs"; line = 46;
      end_line = 46; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![(\"call\".into(), Duration::ZERO)]" };
    { source = "core/src/tools/registry_tests.rs"; line = 52;
      end_line = 59; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![serde_json::json!({ \"type\": \"text\", \"text\": s\
      erde_json::json!({\"hookSpecificOutput\": { \"hookEventN\
      ame\": \"PreToolUse\", \"permissionDecision\": \"allow\"\
      , \"updatedInput\": call.input[\"value\"], }}).to_string\
      (), })]" };
    { source = "core/src/tools/registry_tests.rs"; line = 348;
      end_line = 348; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![synthetic_name, first_name.clone(), second_name]" };
    { source = "core/src/tools/registry_tests.rs"; line = 764;
      end_line = 772; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![codex_config::ConfigLayerEntry::new( codex_config::\
      ConfigLayerSource::User { file: codex_utils_absolute_pat\
      h::AbsolutePathBuf::try_from( workspace.path().join(\"co\
      nfig.toml\"), )?, profile: None, }, codex_config::TomlVa\
      lue::Table(Default::default()), )]" };
    { source = "core/src/tools/registry_tests.rs"; line = 907;
      end_line = 920; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ Some(PreToolUsePayload { tool_name: HookToolName::\
      spawn_agent(), tool_input: serde_json::json!({ \"message\
      \": \"inspect this repo\" }), }), Some(PreToolUsePayload\
       { tool_name: HookToolName::spawn_agent(), tool_input: s\
      erde_json::json!({ \"message\": \"inspect this repo\" })\
      , }), Some(PreToolUsePayload { tool_name: HookToolName::\
      spawn_agent(), tool_input: serde_json::json!({ \"message\
      \": \"inspect this repo\" }), }), ]" };
    { source = "core/src/tools/registry_tests.rs"; line = 1018;
      end_line = 1022; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![serde_json::json!({ \"type\": \"audio\", \"mimeType\
      \": \"audio/wav\", \"data\": \"UklGRiYAAABXQVZFZm10IBAAA\
      AABAAEAwF0AAIC7AAACABAAZGF0YQIAAAAAAA==\", })]" };
    { source = "core/src/tools/registry_tests.rs"; line = 1116;
      end_line = 1119; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![serde_json::json!({ \"type\": \"text\", \"text\": \
      \"original result\", })]" };
    { source = "core/src/tools/registry_tests.rs"; line = 1262;
      end_line = 1304; element_count = 7;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ RecordedToolLifecycle::Start { call_id: \"ok-call\
      \".to_string(), tool_name: ok_tool.clone().with_default_\
      namespace(), root_turn_id: Some(\"root-turn\".to_string(\
      )), }, RecordedToolLifecycle::Finish { call_id: \"ok-cal\
      l\".to_string(), tool_name: ok_tool.with_default_namespa\
      ce(), outcome: codex_extension_api::ToolCallOutcome::Com\
      pleted { success: false }, }, RecordedToolLifecycle::Sta\
      rt { call_id: \"failing-call\".to_string(), tool_name: f\
      ailing_tool.clone(), root_turn_id: Some(\"root-turn\".to\
      _string()), }, RecordedToolLifecycle::Finish { call_id: \
      \"failing-call\".to_string(), tool_name: failing_tool, o\
      utcome: codex_extension_api::ToolCallOutcome::Failed { h\
      andler_executed: true, }, }, RecordedToolLifecycle::Star\
      t { call_id: \"partial-call\".to_string(), tool_name: pa\
      rtial_tool.clone().with_default_namespace(), root_turn_i\
      d: Some(\"root-turn\".to_string()), }, RecordedToolLifec\
      ycle::Finish { call_id: \"partial-call\".to_string(), to\
      ol_name: partial_tool.with_default_namespace(), outcome:\
       codex_extension_api::ToolCallOutcome::Failed { handler_\
      executed: true, }, }, RecordedToolLifecycle::Finish { ca\
      ll_id: \"reviewed-call\".to_string(), tool_name: reviewe\
      d_tool, outcome: codex_extension_api::ToolCallOutcome::F\
      ailed { handler_executed: false, }, }, ]" };
    { source = "core/src/tools/registry_tests.rs"; line = 1426;
      end_line = 1426; element_count = 0;
      form = "empty"; context = "statement";
      reference = false;
      text = "vec![]" };
    { source = "core/src/tools/registry_tests.rs"; line = 1428;
      end_line = 1428; element_count = 1;
      form = "list"; context = "statement";
      reference = false;
      text = "vec![hook.clone()]" };
    { source = "core/src/tools/registry_tests.rs"; line = 1439;
      end_line = 1447; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![codex_config::ConfigLayerEntry::new( codex_config::\
      ConfigLayerSource::User { file: codex_utils_absolute_pat\
      h::AbsolutePathBuf::try_from( workspace.path().join(\"co\
      nfig.toml\"), )?, profile: None, }, codex_config::TomlVa\
      lue::Table(Default::default()), )]" };
    { source = "core/src/tools/router_tests.rs"; line = 124;
      end_line = 124; element_count = 1;
      form = "list"; context = "statement";
      reference = false;
      text = "vec![Arc::new(ExtensionEchoExecutor)]" };
    { source = "core/src/tools/router_tests.rs"; line = 139;
      end_line = 154; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(ResponsesApiToo\
      l { name: \"echo\".to_string(), description: \"Echoes ar\
      guments through an extension tool.\".to_string(), strict\
      : true, parameters: codex_extension_api::parse_tool_inpu\
      t_schema(&json!({ \"type\": \"object\", \"properties\": \
      { \"message\": { \"type\": \"string\" }, }, \"required\"\
      : [\"message\"], \"additionalProperties\": false, })) .e\
      xpect(\"extension schema should parse\"), output_schema:\
       None, defer_loading: None, })]" };
    { source = "core/src/tools/router_tests.rs"; line = 439;
      end_line = 473; element_count = 4;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ mcp_runtime(mcp_tool_info( \"echo\", true, \"mcp__\
      echo__\", \"query_with_delay\", )), RegisteredTool { exp\
      osure: ToolExposure::DirectModelOnly, ..mcp_runtime(mcp_\
      tool_info( \"hello_echo\", false, \"mcp__hello_echo__\",\
       \"query_with_delay\", )) }, RegisteredTool { exposure: \
      ToolExposure::Hidden, ..mcp_runtime(mcp_tool_info( \"hid\
      den_echo\", true, \"mcp__hidden_echo__\", \"query_with_d\
      elay\", )) }, RegisteredTool { exposure: ToolExposure::C\
      odeModeOnly, ..mcp_runtime(mcp_tool_info( \"nested_echo\
      \", true, \"mcp__nested_echo__\", \"query_with_delay\", \
      )) }, ]" };
    { source = "core/src/tools/router_tests.rs"; line = 570;
      end_line = 597; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![DynamicToolSpec::Namespace(DynamicToolNamespaceSpec\
       { name: \"codex_app\".to_string(), description: \"Codex\
       app tools.\".to_string(), tools: vec![ DynamicToolNames\
      paceTool::Function(DynamicToolFunctionSpec { name: hidde\
      n_tool.to_string(), description: \"Hidden until discover\
      ed.\".to_string(), input_schema: json!({ \"type\": \"obj\
      ect\", \"properties\": {}, \"additionalProperties\": fal\
      se, }), output_schema: None, defer_loading: true, }), Dy\
      namicToolNamespaceTool::Function(DynamicToolFunctionSpec\
       { name: visible_tool.to_string(), description: \"Visibl\
      e immediately.\".to_string(), input_schema: json!({ \"ty\
      pe\": \"object\", \"properties\": {}, \"additionalProper\
      ties\": false, }), output_schema: None, defer_loading: f\
      alse, }), ], })]" };
    { source = "core/src/tools/router_tests.rs"; line = 573;
      end_line = 596; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ DynamicToolNamespaceTool::Function(DynamicToolFunc\
      tionSpec { name: hidden_tool.to_string(), description: \
      \"Hidden until discovered.\".to_string(), input_schema: \
      json!({ \"type\": \"object\", \"properties\": {}, \"addi\
      tionalProperties\": false, }), output_schema: None, defe\
      r_loading: true, }), DynamicToolNamespaceTool::Function(\
      DynamicToolFunctionSpec { name: visible_tool.to_string()\
      , description: \"Visible immediately.\".to_string(), inp\
      ut_schema: json!({ \"type\": \"object\", \"properties\":\
       {}, \"additionalProperties\": false, }), output_schema:\
       None, defer_loading: false, }), ]" };
    { source = "core/src/tools/router_tests.rs"; line = 610;
      end_line = 610; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![visible_tool.to_string()]" };
    { source = "core/src/tools/router_tests.rs"; line = 675;
      end_line = 677; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ContentItem::InputText { text: \"extension history\
      \".to_string(), }]" };
    { source = "core/src/tools/sandboxing_tests.rs"; line = 198;
      end_line = 204; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![FileSystemSandboxEntry { path: FileSystemPath::Glob\
      Pattern { pattern: \"**/*.env\".to_string(), }, access: \
      FileSystemAccessMode::Deny, missing_path_behavior: None,\
       }]" };
    { source = "core/src/tools/sandboxing_tests.rs"; line = 273;
      end_line = 295; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ FileSystemSandboxEntry { path: FileSystemPath::Spe\
      cial { value: FileSystemSpecialPath::Root, }, access: Fi\
      leSystemAccessMode::Read, missing_path_behavior: None, }\
      , FileSystemSandboxEntry { path: FileSystemPath::Special\
       { value: FileSystemSpecialPath::project_roots( None), }\
      , access: FileSystemAccessMode::Write, missing_path_beha\
      vior: None, }, FileSystemSandboxEntry { path: FileSystem\
      Path::Path { path: denied_path.clone().into(), }, access\
      : FileSystemAccessMode::Deny, missing_path_behavior: Non\
      e, }, ]" };
    { source = "core/src/tools/sandboxing_tests.rs"; line = 321;
      end_line = 321; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![\"/C\".to_string(), \"echo sandboxed\".to_string()]" };
    { source = "core/src/tools/sandboxing_tests.rs"; line = 345;
      end_line = 345; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![denied_path]" };
    { source = "core/src/tools/sandboxing_tests.rs"; line = 346;
      end_line = 346; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![cwd]" };
    { source = "core/src/tools/sandboxing_tests.rs"; line = 396;
      end_line = 396; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![43123]" };
    { source = "core/src/tools/sandboxing_tests.rs"; line = 400;
      end_line = 405; element_count = 4;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string(), \"\
      printf 'café au lait'\".to_string(), String::new(), ]" };
    { source = "core/src/tools/sandboxing_tests.rs"; line = 440;
      end_line = 440; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![cwd_uri.clone()]" };
    { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 40;
      end_line = 40; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"direct_client\".to_string()]" };
    { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 41;
      end_line = 41; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"excluded_client\".to_string()]" };
    { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 45;
      end_line = 66; element_count = 6;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ dynamic_tool(Some(\"client\"), \"eager\", false), \
      dynamic_tool(Some(\"client\"), \"deferred\", true), dyna\
      mic_tool(Some(\"direct_client\"), \"eager\", false), dyn\
      amic_tool( Some(\"excluded_client\"), \"eager\", false, \
      ), dynamic_tool( None, \"client_echo\", false, ), dynami\
      c_tool( None, \"update_plan\", false, ), ]" };
    { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 122;
      end_line = 122; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"client\".to_string()]" };
    { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 123;
      end_line = 123; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"client\".to_string()]" };
    { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 132;
      end_line = 140; element_count = 3;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ dynamic_tool(Some(\"client\"), \"eager\", false), \
      dynamic_tool(Some(\"client\"), \"deferred\", true), dyna\
      mic_tool( None, \"client_echo\", false, ), ]" };
    { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 141;
      end_line = 146; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"sample\", \"mcp__sample\", \"lookup\
      \", ToolExposure::Direct, )]" };
    { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 178;
      end_line = 178; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"mcp__allowed\".to_string()]" };
    { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 183;
      end_line = 189; element_count = 5;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ ToolName::plain(\"exec\"), ToolName::plain(\"wait\
      \"), allowed_mcp.clone(), hidden_mcp.clone(), ToolName::\
      plain(\"allowed_dynamic\"), ]" };
    { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 196;
      end_line = 207; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ mcp_runtime(\"allowed\", \"mcp__allowed\", \"looku\
      p\", ToolExposure::Direct), mcp_runtime( \"allowed\", \"\
      mcp__allowed\", \"over_budget\", ToolExposure::Hidden, )\
      , mcp_runtime(\"denied\", \"mcp__denied\", \"lookup\", T\
      oolExposure::Direct), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 330;
      end_line = 337; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(ResponsesApiToo\
      l { name: self.tool_name.to_string(), description: \"Tes\
      t namespace tool.\".to_string(), strict: false, defer_lo\
      ading: None, parameters: codex_tools::JsonSchema::defaul\
      t(), output_schema: None, })]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 366;
      end_line = 366; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"message\".to_string()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 451;
      end_line = 453; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ codex_protocol::dynamic_tools::DynamicToolNamespac\
      eTool::Function(function), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 462;
      end_line = 470; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![DiscoverableTool::Plugin(Box::new(DiscoverablePlugi\
      nInfo { id: \"github@openai-curated-remote\".to_string()\
      , remote_plugin_id: None, name: \"GitHub\".to_string(), \
      description: Some(\"Work with GitHub repositories\".to_s\
      tring()), has_skills: true, mcp_server_names: Vec::new()\
      , app_connector_ids: Vec::new(), }))]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 505;
      end_line = 509; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ ToolName::namespaced(\"kept\", \"lookup\"), ToolNa\
      me::plain(\"exec\"), ToolName::plain(\"wait\"), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 529;
      end_line = 532; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ mcp_runtime(\"kept\", \"kept\", \"lookup\", ToolEx\
      posure::Deferred), mcp_runtime(\"excluded\", \"excluded\
      \", \"lookup\", ToolExposure::Deferred), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 560;
      end_line = 560; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"exec\", \"wait\", \"keptlookup\"]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 566;
      end_line = 566; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ToolName::namespaced(\"kept\", \"lookup\")]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 594;
      end_line = 594; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ToolName::plain(\"update_plan\")]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 671;
      end_line = 671; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"exec_command\", \"write_stdin\", \"view_image\"]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 725;
      end_line = 729; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ codex_code_mode::PUBLIC_TOOL_NAME, codex_code_mode\
      ::WAIT_TOOL_NAME, \"view_image\", ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 802;
      end_line = 807; element_count = 4;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ \"environment_info\", \"exec_command\", \"write_st\
      din\", \"view_image\", ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 809;
      end_line = 809; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"environment_info\"]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 832;
      end_line = 832; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![secondary_workspace_root]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1034;
      end_line = 1034; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"message_user\".to_string()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1081;
      end_line = 1086; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"reserved\", \"tool_search\", \"inspe\
      ct\", ToolExposure::Direct, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1115;
      end_line = 1115; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ToolName::namespaced(\"permissions\", \"request_per\
      missions\")]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1261;
      end_line = 1268; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ dynamic_tool( None, \"exec_command\", false, ), dy\
      namic_tool(Some(\"client\"), \"exec_command\", false), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1502;
      end_line = 1502; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"reports\".to_string()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1578;
      end_line = 1578; element_count = 0;
      form = "empty"; context = "call-argument";
      reference = false;
      text = "vec![]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1592;
      end_line = 1597; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"direct\", \"mcp__direct\", \"lookup\
      \", ToolExposure::Direct, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1608;
      end_line = 1613; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"searchable\", \"mcp__searchable\", \
      \"lookup\", ToolExposure::Deferred, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1675;
      end_line = 1694; element_count = 3;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ mcp_runtime( \"reserved_direct\", \"tool_search\",\
       \"inspect\", ToolExposure::Direct, ), mcp_runtime( \"re\
      served_deferred\", \"tool_search\", \"tool_search_tool\"\
      , ToolExposure::Deferred, ), mcp_runtime( \"searchable\"\
      , \"mcp__searchable\", \"lookup\", ToolExposure::Deferre\
      d, ), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1735;
      end_line = 1740; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"searchable\", \"mcp__searchable\", \
      \"lookup\", ToolExposure::Deferred, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1796;
      end_line = 1796; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"functions\".to_string()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1800;
      end_line = 1805; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"searchable\", \"mcp__searchable\", \
      \"lookup\", ToolExposure::Deferred, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1852;
      end_line = 1856; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![dynamic_tool( None, \"tool_search\", false, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1858;
      end_line = 1863; element_count = 1;
      form = "list"; context = "statement";
      reference = false;
      text = "vec![mcp_runtime( \"searchable\", \"mcp__searchable\", \
      \"lookup\", ToolExposure::Deferred, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1896;
      end_line = 1896; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"functions\".to_string()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1920;
      end_line = 1925; element_count = 1;
      form = "list"; context = "statement";
      reference = false;
      text = "vec![mcp_runtime( \"searchable\", \"mcp__searchable\", \
      \"lookup\", ToolExposure::Deferred, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 1986;
      end_line = 1994; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ mcp_runtime(\"registry\", \"mcp__registry\", \"dir\
      ect\", ToolExposure::Direct), mcp_runtime( \"registry\",\
       \"mcp__registry\", \"deferred\", ToolExposure::Deferred\
      , ), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2181;
      end_line = 2186; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"registry\", \"mcp__registry\", \"loo\
      kup\", ToolExposure::Direct, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2187;
      end_line = 2196; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ Arc::new(TestNamespaceExtensionTool { namespace: \
      \"mcp__registry\", tool_name: \"lookup\", }), Arc::new(T\
      estNamespaceExtensionTool { namespace: \"registry_extens\
      ion\", tool_name: \"lookup\", }), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2197;
      end_line = 2201; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![dynamic_tool( Some(\"registry_dynamic\"), \"lookup\
      \", false, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2250;
      end_line = 2255; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"registry\", \"mcp__registry\", \"loo\
      kup\", ToolExposure::Direct, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2256;
      end_line = 2259; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![Arc::new(TestNamespaceExtensionTool { namespace: \"\
      mcp__registry\", tool_name: \"lookup\", })]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2268;
      end_line = 2272; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![dynamic_tool( None, \"update_plan\", false, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2281;
      end_line = 2285; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![dynamic_tool( None, codex_code_mode::PUBLIC_TOOL_NA\
      ME, false, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2294;
      end_line = 2299; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"registry\", \"mcp__registry\", \"loo\
      kup\", ToolExposure::Deferred, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2300;
      end_line = 2304; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![dynamic_tool( None, codex_tools::TOOL_SEARCH_TOOL_N\
      AME, false, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2313;
      end_line = 2318; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"reserved\", \"tool_search\", \"tool_\
      search_tool\", ToolExposure::Deferred, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2327;
      end_line = 2335; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ mcp_runtime(\"reserved\", \"tool_search\", \"inspe\
      ct\", ToolExposure::Direct), mcp_runtime( \"searchable\"\
      , \"mcp__searchable\", \"lookup\", ToolExposure::Deferre\
      d, ), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2353;
      end_line = 2356; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ mcp_runtime(\"first\", \"shared\", \"lookup\", fir\
      st_exposure), mcp_runtime(\"second\", \"shared\", \"list\
      \", second_exposure), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2428;
      end_line = 2440; element_count = 3;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ RegisteredTool { runtime: Arc::new( McpHandler::ne\
      w(undocumented_tool).expect(\"MCP tool spec should build\
      \"), ), exposure: ToolExposure::Direct, native_review: D\
      efault::default(), is_trusted: false, model_spec: None, \
      }, mcp_runtime(\"shared\", \"shared\", \"lookup\", ToolE\
      xposure::Direct), mcp_runtime(\"shared\", \"shared\", \"\
      list\", ToolExposure::Direct), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2486;
      end_line = 2489; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ runtime(\"lookup\", first_description), runtime(\"\
      list\", second_description), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2513;
      end_line = 2516; element_count = 2;
      form = "list"; context = "field";
      reference = false;
      text = "vec![ dynamic_tool(Some(\"first\"), \"lookup\", false), \
      dynamic_tool(Some(\"second\"), \"lookup\", false), ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2551;
      end_line = 2556; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"winner\", \"normalized-alias\", \"lo\
      okup\", winner_exposure, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2557;
      end_line = 2561; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![dynamic_tool( Some(\"normalized_alias\"), \"lookup\
      \", shadow_is_deferred, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2632;
      end_line = 2632; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![Arc::new(DeferredExtensionTool)]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2972;
      end_line = 2972; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"codex_settings\".into()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 2982;
      end_line = 2986; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![dynamic_tool( Some(\"codex_app\"), \"lookup\", fals\
      e, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3008;
      end_line = 3012; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![dynamic_tool( Some(\"codex_app\"), \"lookup\", fals\
      e, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3095;
      end_line = 3095; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"direct_only\".to_string()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3099;
      end_line = 3103; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![dynamic_tool( Some(\"direct_only\"), \"lookup\", tr\
      ue, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3138;
      end_line = 3138; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"functions\".to_string()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3162;
      end_line = 3162; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"excluded\".to_string()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3166;
      end_line = 3170; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![dynamic_tool( Some(\"excluded\"), \"lookup\", true,\
       )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3200;
      end_line = 3200; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![\"functions\".to_string(), \"permissions\".to_strin\
      g()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3699;
      end_line = 3706; element_count = 5;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ \"exec\", \"wait\", \"list_agent_models\", \"agent\
      s\", \"web_search\", ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3791;
      end_line = 3794; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![Arc::new(TestNamespaceExtensionTool { namespace: \"\
      web\", tool_name: \"run\", })]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 3992;
      end_line = 3995; element_count = 1;
      form = "list"; context = "statement";
      reference = false;
      text = "vec![Arc::new(TestNamespaceExtensionTool { namespace: \"\
      web\", tool_name: \"run\", })]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4037;
      end_line = 4042; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"browser_collision\", \"web\", \"run\
      \", ToolExposure::Direct, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4043;
      end_line = 4046; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![Arc::new(TestNamespaceExtensionTool { namespace: \"\
      web\", tool_name: \"run\", })]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4070;
      end_line = 4070; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![InputModality::Image]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4074;
      end_line = 4074; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![image_generation_tool.clone()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4087;
      end_line = 4087; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![InputModality::Image]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4091;
      end_line = 4091; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![image_generation_tool.clone()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4102;
      end_line = 4102; element_count = 0;
      form = "empty"; context = "binding-or-assignment";
      reference = false;
      text = "vec![]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4106;
      end_line = 4106; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![image_generation_tool.clone()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4118;
      end_line = 4118; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![InputModality::Image]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4122;
      end_line = 4122; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![image_generation_tool]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4145;
      end_line = 4145; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![\"text\".to_string(), \"image\".to_string()]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4154;
      end_line = 4154; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![InputModality::Image]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4160;
      end_line = 4169; element_count = 5;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ codex_code_mode::PUBLIC_TOOL_NAME, codex_code_mode\
      ::WAIT_TOOL_NAME, \"list_agent_models\", MULTI_AGENT_V2_\
      NAMESPACE, \"web_search\", ]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4185;
      end_line = 4189; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![dynamic_tool( Some(\"web\"), \"run\", false, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4202;
      end_line = 4207; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![mcp_runtime( \"web_server\", \"web\", \"run\", Tool\
      Exposure::Direct, )]" };
    { source = "core/src/tools/spec_plan_tests.rs"; line = 4220;
      end_line = 4223; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![Arc::new(TestNamespaceExtensionTool { namespace: \"\
      web\", tool_name: \"run\", })]" };
  ]
