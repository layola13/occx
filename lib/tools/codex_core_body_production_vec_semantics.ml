(* Completeness deepening round 85 (2026-12-26, tools
   line): body-level production-file [vec!] macro
   invocations -- the first [vec!] partition, 137
   occurrences in this module (core share; see
   codex_body_production_vec_semantics for the census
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
   never a defaulted command, scope, approval key or
   patch hunk.  ococ overlap: OCaml list literals
   have no Rust [vec!] repeat / move semantics to
   reuse; registered only, no replacement.  *)

open Codex_body_production_vec_semantics

let bodied_occurrences = 137

let all_occurrences : production_vec list =
  [
    { source = "core/src/tools/approvals.rs"; line = 317;
      end_line = 325;
      element_count = 1;
      form = "list";
      context = "match-arm";
      reference = false;
      text = "vec![ApprovalCacheKey::ExecCommand(UnifiedExecApprov\
      alKey { environment_id: environment_id.clone(), exec\
      utable: command.first().cloned(), command: canonical\
      ize_command_for_approval(command), cwd: cwd.clone(),\
       tty: *tty, sandbox_permissions: *sandbox_permission\
      s, additional_permissions: additional_permissions.cl\
      one(), })]" };
    { source = "core/src/tools/approvals.rs"; line = 872;
      end_line = 876;
      element_count = 3;
      form = "list";
      context = "statement";
      reference = false;
      text = "vec![ ReviewDecision::Approved, ReviewDecision::deni\
      ed(\"rejected by user\"), ReviewDecision::Abort, ]" };
    { source = "core/src/tools/approvals.rs"; line = 918;
      end_line = 923;
      element_count = 4;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ \"write_stdin\".to_string(), \"--session-id\".\
      to_string(), process_id.to_string(), input.clone(), \
      ]" };
    { source = "core/src/tools/approvals.rs"; line = 929;
      end_line = 929;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ReviewDecision::Approved, ReviewDecision::Abort\
      ]" };
    { source = "core/src/tools/context.rs"; line = 91;
      end_line = 91;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![(\"environment_id\", Arc::new(env.clone()))]" };
    { source = "core/src/tools/context.rs"; line = 111;
      end_line = 111;
      element_count = 1;
      form = "list";
      context = "return";
      reference = false;
      text = "vec![id]" };
    { source = "core/src/tools/context.rs"; line = 378;
      end_line = 378;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![FunctionCallOutputContentItem::InputText { text\
       }]" };
    { source = "core/src/tools/context.rs"; line = 437;
      end_line = 439;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![FunctionCallOutputContentItem::InputText { text\
      : self.text.clone(), }]" };
    { source = "core/src/tools/context.rs"; line = 502;
      end_line = 504;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![FunctionCallOutputContentItem::InputText { text\
      : self.message.clone(), }]" };
    { source = "core/src/tools/context.rs"; line = 546;
      end_line = 548;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![FunctionCallOutputContentItem::InputText { text\
      : self.response_text(), }]" };
    { source = "core/src/tools/executed_tool_calls.rs"; line = 726;
      end_line = 726;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![call.clone()]" };
    { source = "core/src/tools/executed_tool_calls.rs"; line = 838;
      end_line = 838;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![patch.name()]" };
    { source = "core/src/tools/hook_names.rs"; line = 37;
      end_line = 37;
      element_count = 2;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"Write\".to_string(), \"Edit\".to_string()]" };
    { source = "core/src/tools/hook_names.rs"; line = 49;
      end_line = 49;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"Agent\".to_string()]" };
    { source = "core/src/tools/multi_agent_tool.rs"; line = 118;
      end_line = 118;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(tool)]" };
    { source = "core/src/tools/network_approval.rs"; line = 888;
      end_line = 888;
      element_count = 2;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![\"network-access\".to_string(), target.clone()]" };
    { source = "core/src/tools/parallel.rs"; line = 1237;
      end_line = 1244;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ ( \"call-1\".to_string(), ToolCallOutcome::Com\
      pleted { success: true } ), (\"held-at-start\".to_st\
      ring(), ToolCallOutcome::Aborted), (\"call-2\".to_st\
      ring(), ToolCallOutcome::Aborted), ]" };
    { source = "core/src/tools/code_mode/delegate.rs"; line = 572;
      end_line = 584;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ResponseItemEnvelope { item: ResponseItem::Cust\
      omToolCallOutput { id: None, call_id, name: Some(PUB\
      LIC_TOOL_NAME.to_string()), output: FunctionCallOutp\
      utPayload::from_text(text), internal_chat_message_me\
      tadata_passthrough: None, }, metadata: Some(CodexHar\
      nessMetadata { history_truncation_token_limit: Some(\
      output_token_limit), ..Default::default() }), }]" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 589;
      end_line = 591;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![FunctionCallOutputContentItem::InputText { text\
      : \"0123456789012345678901234567890123456789\".to_st\
      ring(), }]" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 595;
      end_line = 602;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![FunctionCallOutputContentItem::InputText { text\
      : concat!( \"Warning: truncated output (original tok\
      en count: 10)\\n\", \"Total output lines: 1\\n\\n\",\
       \"0123456789…5 tokens truncated…0123456789\" ) .to_\
      string(), }]" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 608;
      end_line = 611;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![FunctionCallOutputContentItem::inline_audio(for\
      mat!( \"data:audio/wav;base64,{}\", \"A\".repeat(100\
      ) ))]" };
    { source = "core/src/tools/code_mode/mod.rs"; line = 615;
      end_line = 617;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![FunctionCallOutputContentItem::InputText { text\
      : \"[omitted 1 audio items ...]\".to_string(), }]" };
    { source = "core/src/tools/code_mode/wait_spec.rs"; line = 62;
      end_line = 62;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"cell_id\".to_string()]" };
    { source = "core/src/tools/code_mode/wait_spec.rs"; line = 119;
      end_line = 119;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"cell_id\".to_string()]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 158;
      end_line = 158;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![observation]" };
    { source = "core/src/tools/executed_tool_calls/seen_ids.rs"; line = 27;
      end_line = 27;
      element_count = 1;
      form = "repeat";
      context = "field";
      reference = false;
      text = "vec![0; ID_FILTER_WORDS]" };
    { source = "core/src/tools/handlers/apply_patch.rs"; line = 286;
      end_line = 286;
      element_count = 0;
      form = "empty";
      context = "call-argument";
      reference = false;
      text = "vec![]" };
    { source = "core/src/tools/handlers/config.rs"; line = 156;
      end_line = 159;
      element_count = 2;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ json!({\"const\": \"no\", \"title\": \"Keep cu\
      rrent settings\"}), json!({\"const\": \"now\", \"tit\
      le\": \"Apply for this session\"}), ]" };
    { source = "core/src/tools/handlers/config.rs"; line = 233;
      end_line = 244;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(ResponsesAp\
      iTool { name: self.tool_name().name, description: de\
      scription.into(), strict: false, defer_loading: None\
      , parameters: JsonSchema::object( properties, None, \
      Some(false.into()), ), output_schema: None, })]" };
    { source = "core/src/tools/handlers/current_time.rs"; line = 39;
      end_line = 39;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![self.0.body().into()]" };
    { source = "core/src/tools/handlers/current_time.rs"; line = 65;
      end_line = 86;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(ResponsesAp\
      iTool { name: TOOL_NAME.to_string(), description: \"\
      Return the current time in UTC.\".to_string(), stric\
      t: false, defer_loading: None, parameters: JsonSchem\
      a::object( BTreeMap::new(), None, Some(false.into())\
      , ), output_schema: Some(json!({ \"type\": \"object\
      \", \"properties\": { \"current_time\": { \"type\": \
      \"string\", \"description\": \"Current UTC time form\
      atted as YYYY-MM-DD HH:MM:SS UTC.\" } }, \"required\
      \": [\"current_time\"], \"additionalProperties\": fa\
      lse }).into()), })]" };
    { source = "core/src/tools/handlers/dynamic.rs"; line = 76;
      end_line = 76;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(output_tool\
      )]" };
    { source = "core/src/tools/handlers/dynamic.rs"; line = 230;
      end_line = 230;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![DynamicToolCallOutputContentItem::InputText { t\
      ext }]" };
    { source = "core/src/tools/handlers/environment_info.rs"; line = 80;
      end_line = 80;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"environment_id\".to_string()]" };
    { source = "core/src/tools/handlers/extension_tools.rs"; line = 487;
      end_line = 489;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ContentItem::InputText { text: \"extension hist\
      ory\".to_string(), }]" };
    { source = "core/src/tools/handlers/extension_tools.rs"; line = 578;
      end_line = 578;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![expected_history_item]" };
    { source = "core/src/tools/handlers/extension_tools.rs"; line = 651;
      end_line = 653;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![EventMsg::ImageGenerationBegin(ImageGenerationB\
      eginEvent { call_id: \"call-image\".to_string(), })]" };
    { source = "core/src/tools/handlers/extension_tools.rs"; line = 661;
      end_line = 675;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![EventMsg::ImageGenerationEnd(ImageGenerationEnd\
      Event { call_id: \"call-image\".to_string(), status:\
       \"completed\".to_string(), revised_prompt: Some(\"A\
       tiny blue square\".to_string()), image: GeneratedIm\
      ageRef::Inline { result: Arc::from(\"cG5n\"), }, tra\
      nsparent_background: Some(true), failure: None, save\
      d_path: Some(expected_path.clone().into()), saved_pa\
      th_uri: None, input_images: Vec::new(), generation_i\
      d: None, image_metadata: Default::default(), })]" };
    { source = "core/src/tools/handlers/get_additional_context.rs"; line = 79;
      end_line = 79;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"key\".into()]" };
    { source = "core/src/tools/handlers/get_additional_context.rs"; line = 90;
      end_line = 90;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(read)]" };
    { source = "core/src/tools/handlers/get_context_remaining.rs"; line = 49;
      end_line = 49;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![self.fragment().into()]" };
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; line = 120;
      end_line = 141;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ RequestPluginInstallEntry { id: \"sample@opena\
      i-curated\".to_string(), name: \"Sample Plugin\".to_\
      string(), description: Some( \"x\".repeat(MAX_LIST_A\
      VAILABLE_PLUGINS_TO_INSTALL_DESCRIPTION_CHARS + 1), \
      ), tool_type: DiscoverableToolType::Plugin, has_skil\
      ls: true, mcp_server_names: vec![\"sample-mcp\".to_s\
      tring()], app_connector_ids: vec![\"connector-sample\
      \".to_string()], }, RequestPluginInstallEntry { id: \
      \"calendar@openai-curated\".to_string(), name: \"Cal\
      endar\".to_string(), description: Some(\"calendar\".\
      to_string()), tool_type: DiscoverableToolType::Plugi\
      n, has_skills: false, mcp_server_names: Vec::new(), \
      app_connector_ids: Vec::new(), }, ]" };
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; line = 129;
      end_line = 129;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"sample-mcp\".to_string()]" };
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; line = 130;
      end_line = 130;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"connector-sample\".to_string()]" };
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; line = 146;
      end_line = 167;
      element_count = 2;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ RequestPluginInstallEntry { id: \"calendar@ope\
      nai-curated\".to_string(), name: \"Calendar\".to_str\
      ing(), description: Some(\"calendar\".to_string()), \
      tool_type: DiscoverableToolType::Plugin, has_skills:\
       false, mcp_server_names: Vec::new(), app_connector_\
      ids: Vec::new(), }, RequestPluginInstallEntry { id: \
      \"sample@openai-curated\".to_string(), name: \"Sampl\
      e Plugin\".to_string(), description: Some( \"x\".rep\
      eat(MAX_LIST_AVAILABLE_PLUGINS_TO_INSTALL_DESCRIPTIO\
      N_CHARS,) ), tool_type: DiscoverableToolType::Plugin\
      , has_skills: true, mcp_server_names: vec![\"sample-\
      mcp\".to_string()], app_connector_ids: vec![\"connec\
      tor-sample\".to_string()], }, ]" };
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; line = 164;
      end_line = 164;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"sample-mcp\".to_string()]" };
    { source = "core/src/tools/handlers/list_available_plugins_to_install.rs"; line = 165;
      end_line = 165;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"connector-sample\".to_string()]" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 656;
      end_line = 659;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![( \"mcp_server\", self.definition.tool_info.ser\
      ver_name().to_owned(), )]" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 749;
      end_line = 749;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(tool)]" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 783;
      end_line = 788;
      element_count = 4;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ flat_tool_name(&tool_name).into_owned(), info.\
      callable_name.clone(), info.tool.name.to_string(), i\
      nfo.server_name().to_owned(), ]" };
    { source = "core/src/tools/handlers/mcp.rs"; line = 954;
      end_line = 957;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![json!({ \"type\": \"text\", \"text\": \"notes\"\
       })]" };
    { source = "core/src/tools/handlers/mcp_resource.rs"; line = 403;
      end_line = 403;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![serde_json::json!({\"type\": \"text\", \"text\"\
      : content})]" };
    { source = "core/src/tools/handlers/mcp_resource_spec.rs"; line = 147;
      end_line = 147;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"server\".to_string(), \"uri\".to_string()]" };
    { source = "core/src/tools/handlers/mcp_resource_spec.rs"; line = 186;
      end_line = 186;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(tool)]" };
    { source = "core/src/tools/handlers/mod.rs"; line = 466;
      end_line = 468;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ AbsolutePathBuf::from_absolute_path(path).expe\
      ct(\"absolute path\"), ]" };
    { source = "core/src/tools/handlers/mod.rs"; line = 568;
      end_line = 583;
      element_count = 2;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ FileSystemSandboxEntry { path: FileSystemPath:\
      :Special { value: FileSystemSpecialPath::project_roo\
      ts( None), }, access: FileSystemAccessMode::Write, m\
      issing_path_behavior: None, }, FileSystemSandboxEntr\
      y { path: FileSystemPath::GlobPattern { pattern: \"*\
      */*.env\".to_string(), }, access: FileSystemAccessMo\
      de::Deny, missing_path_behavior: None, }, ]" };
    { source = "core/src/tools/handlers/mod.rs"; line = 625;
      end_line = 625;
      element_count = 2;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![concrete.clone(), symbolic]" };
    { source = "core/src/tools/handlers/mod.rs"; line = 632;
      end_line = 632;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![concrete]" };
    { source = "core/src/tools/handlers/multi_agents_common.rs"; line = 217;
      end_line = 220;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![UserInput::Text { text: message, text_elements:\
       Vec::new(), }]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 99;
      end_line = 115;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(ResponsesAp\
      iTool { name: \"spawn_agent\".to_string(), descripti\
      on: spawn_agent_tool_description( available_models_d\
      escription.as_deref(), options.model_catalog_in_cont\
      ext, (!options.hide_agent_type_model_reasoning && !o\
      ptions.hide_model_catalog_in_context) .then_some(SPA\
      WN_AGENT_MODEL_CATALOG_GUIDANCE), inherited_model_gu\
      idance, return_value_description, options.usage_hint\
      _text, ), strict: false, defer_loading: None, parame\
      ters: JsonSchema::object(properties, None, Some(fals\
      e.into())), output_schema: Some(spawn_agent_output_s\
      chema_v1().into()), })]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 178;
      end_line = 178;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"task_name\".to_string(), \"message\".to_strin\
      g()]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 213;
      end_line = 221;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(ResponsesAp\
      iTool { name: \"send_input\".to_string(), descriptio\
      n: \"Send a message to an existing agent. Use interr\
      upt=true to redirect work immediately. You should re\
      use the agent by send_input if you believe your assi\
      gned task is highly dependent on the context of a pr\
      evious task.\" .to_string(), strict: false, defer_lo\
      ading: None, parameters: JsonSchema::object(properti\
      es, Some(vec![\"target\".to_string()]), Some(false.i\
      nto())), output_schema: Some(send_input_output_schem\
      a().into()), })]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 219;
      end_line = 219;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"target\".to_string()]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 250;
      end_line = 250;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"target\".to_string(), \"message\".to_string()\
      ]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 281;
      end_line = 281;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"target\".to_string(), \"message\".to_string()\
      ]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 295;
      end_line = 304;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(ResponsesAp\
      iTool { name: \"resume_agent\".to_string(), descript\
      ion: \"Resume a previously closed agent by id so it \
      can receive send_input and wait_agent calls.\" .to_s\
      tring(), strict: false, defer_loading: None, paramet\
      ers: JsonSchema::object(properties, Some(vec![\"id\"\
      .to_string()]), Some(false.into())), output_schema: \
      Some(resume_agent_output_schema().into()), })]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 302;
      end_line = 302;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"id\".to_string()]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 312;
      end_line = 320;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(ResponsesAp\
      iTool { name: \"wait_agent\".to_string(), descriptio\
      n: \"Wait for agents to reach a final status. Comple\
      ted statuses may include the agent's final message. \
      Returns empty status when timed out. Once the agent \
      reaches a final status, a notification message will \
      be received containing the same completed status.\" \
      .to_string(), strict: false, defer_loading: None, pa\
      rameters: wait_agent_tool_parameters_v1(options), ou\
      tput_schema: Some(wait_output_schema_v1().into()), }\
      )]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 366;
      end_line = 378;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(ResponsesAp\
      iTool { name: \"close_agent\".to_string(), descripti\
      on: \"Close an agent and any open descendants when t\
      hey are no longer needed, and return the target agen\
      t's previous status before shutdown was requested. C\
      ompleted agents remain open and count toward the con\
      currency limit until closed. Don't keep agents open \
      for too long if they are not needed anymore.\".to_st\
      ring(), strict: false, defer_loading: None, paramete\
      rs: JsonSchema::object(properties, Some(vec![\"targe\
      t\".to_string()]), Some(false.into())), output_schem\
      a: Some( agent_previous_status_output_schema( \"The \
      agent status observed before shutdown was requested.\
      \", ) .into(), ), })]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 371;
      end_line = 371;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"target\".to_string()]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 395;
      end_line = 395;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"target\".to_string()]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 413;
      end_line = 413;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"target\".to_string()]" };
    { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 956;
      end_line = 956;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"targets\".to_string()]" };
    { source = "core/src/tools/handlers/plan_spec.rs"; line = 16;
      end_line = 16;
      element_count = 3;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![json!(\"pending\"), json!(\"in_progress\"), jso\
      n!(\"completed\")]" };
    { source = "core/src/tools/handlers/plan_spec.rs"; line = 34;
      end_line = 34;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"step\".to_string(), \"status\".to_string()]" };
    { source = "core/src/tools/handlers/plan_spec.rs"; line = 53;
      end_line = 53;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"plan\".to_string()]" };
    { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 242;
      end_line = 247;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![PluginInstallRequestedPlugin { plugin_id: plugi\
      n.id.clone(), remote_plugin_id: plugin.remote_plugin\
      _id.clone(), plugin_name: plugin.name.clone(), conne\
      ctor_ids: plugin.app_connector_ids.clone(), }]" };
    { source = "core/src/tools/handlers/request_plugin_install_spec.rs"; line = 41;
      end_line = 46;
      element_count = 4;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ \"tool_type\".to_string(), \"action_type\".to_\
      string(), \"tool_id\".to_string(), \"suggest_reason\
      \".to_string(), ]" };
    { source = "core/src/tools/handlers/request_plugin_install_spec.rs"; line = 68;
      end_line = 68;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"plugin_id\".to_string(), \"suggest_reason\".t\
      o_string()]" };
    { source = "core/src/tools/handlers/request_plugin_install_spec.rs"; line = 135;
      end_line = 140;
      element_count = 4;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ \"tool_type\".to_string(), \"action_type\".to_\
      string(), \"tool_id\".to_string(), \"suggest_reason\
      \".to_string(), ]" };
    { source = "core/src/tools/handlers/request_plugin_install_spec.rs"; line = 182;
      end_line = 182;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"plugin_id\".to_string(), \"suggest_reason\".t\
      o_string()]" };
    { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 52;
      end_line = 52;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"title\".to_string()]" };
    { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 66;
      end_line = 66;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"questions\".to_string()]" };
    { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 118;
      end_line = 118;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![question.title.clone()]" };
    { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 134;
      end_line = 136;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![AgentMessageContent::Text { text: messages.join\
      (\"\\n\\n\"), }]" };
    { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 43;
      end_line = 43;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(tool)]" };
    { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 68;
      end_line = 68;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"label\".to_string(), \"description\".to_strin\
      g()]" };
    { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 100;
      end_line = 105;
      element_count = 4;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ \"id\".to_string(), \"header\".to_string(), \"\
      question\".to_string(), \"options\".to_string(), ]" };
    { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 120;
      end_line = 120;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"questions\".to_string()]" };
    { source = "core/src/tools/handlers/send_message_to_user_async.rs"; line = 73;
      end_line = 73;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"message\".to_string()]" };
    { source = "core/src/tools/handlers/send_message_to_user_async.rs"; line = 110;
      end_line = 110;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![AgentMessageContent::Text { text: message }]" };
    { source = "core/src/tools/handlers/shell_spec.rs"; line = 107;
      end_line = 107;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"cmd\".to_string()]" };
    { source = "core/src/tools/handlers/shell_spec.rs"; line = 146;
      end_line = 146;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"session_id\".to_string()]" };
    { source = "core/src/tools/handlers/shell_spec.rs"; line = 191;
      end_line = 191;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"permissions\".to_string()]" };
    { source = "core/src/tools/handlers/shell_spec.rs"; line = 199;
      end_line = 199;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(tool)]" };
    { source = "core/src/tools/handlers/shell_spec.rs"; line = 240;
      end_line = 240;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![json!(\"use_default\")]" };
    { source = "core/src/tools/handlers/sleep.rs"; line = 50;
      end_line = 62;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(ResponsesAp\
      iTool { name: TOOL_NAME.to_string(), description: \"\
      Pause execution for a specified duration. The sleep \
      ends early when new input arrives for the active tur\
      n. Returns the elapsed wall-clock time.\" .to_string\
      (), strict: false, defer_loading: None, parameters: \
      JsonSchema::object( properties, Some(vec![\"duration\
      _ms\".to_string()]), Some(false.into()), ), output_s\
      chema: None, })]" };
    { source = "core/src/tools/handlers/sleep.rs"; line = 58;
      end_line = 58;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"duration_ms\".to_string()]" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 566;
      end_line = 566;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![handler.search_infos[1].entry.to_loadable_spec(\
      )]" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 674;
      end_line = 725;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ LoadableToolSpec::Namespace(ResponsesApiNamesp\
      ace { name: \"mcp__calendar\".to_string(), descripti\
      on: \"Tools in the mcp__calendar namespace.\".to_str\
      ing(), tools: vec![ ResponsesApiNamespaceTool::Funct\
      ion(ResponsesApiTool { name: \"create_event\".to_str\
      ing(), description: \"Create events desktop tool\".t\
      o_string(), strict: false, defer_loading: Some(true)\
      , parameters: codex_tools::JsonSchema::object( Defau\
      lt::default(), None, Some(false.into()), ), output_s\
      chema: None, }), ResponsesApiNamespaceTool::Function\
      (ResponsesApiTool { name: \"list_events\".to_string(\
      ), description: \"List events desktop tool\".to_stri\
      ng(), strict: false, defer_loading: Some(true), para\
      meters: codex_tools::JsonSchema::object( Default::de\
      fault(), None, Some(false.into()), ), output_schema:\
       None, }), ], }), LoadableToolSpec::Namespace(Respon\
      sesApiNamespace { name: \"codex_app\".to_string(), d\
      escription: \"Tools in the codex_app namespace.\".to\
      _string(), tools: vec![ResponsesApiNamespaceTool::Fu\
      nction(ResponsesApiTool { name: \"automation_update\
      \".to_string(), description: \"Create, update, view,\
       or delete recurring automations.\" .to_string(), st\
      rict: false, defer_loading: Some(true), parameters: \
      codex_tools::JsonSchema::object( std::collections::B\
      TreeMap::from([( \"mode\".to_string(), codex_tools::\
      JsonSchema::string( None), )]), Some(vec![\"mode\".t\
      o_string()]), Some(false.into()), ), output_schema: \
      None, })], }), ]" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 678;
      end_line = 703;
      element_count = 2;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ ResponsesApiNamespaceTool::Function(ResponsesA\
      piTool { name: \"create_event\".to_string(), descrip\
      tion: \"Create events desktop tool\".to_string(), st\
      rict: false, defer_loading: Some(true), parameters: \
      codex_tools::JsonSchema::object( Default::default(),\
       None, Some(false.into()), ), output_schema: None, }\
      ), ResponsesApiNamespaceTool::Function(ResponsesApiT\
      ool { name: \"list_events\".to_string(), description\
      : \"List events desktop tool\".to_string(), strict: \
      false, defer_loading: Some(true), parameters: codex_\
      tools::JsonSchema::object( Default::default(), None,\
       Some(false.into()), ), output_schema: None, }), ]" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 708;
      end_line = 723;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![ResponsesApiNamespaceTool::Function(ResponsesAp\
      iTool { name: \"automation_update\".to_string(), des\
      cription: \"Create, update, view, or delete recurrin\
      g automations.\" .to_string(), strict: false, defer_\
      loading: Some(true), parameters: codex_tools::JsonSc\
      hema::object( std::collections::BTreeMap::from([( \"\
      mode\".to_string(), codex_tools::JsonSchema::string(\
       None), )]), Some(vec![\"mode\".to_string()]), Some(\
      false.into()), ), output_schema: None, })]" };
    { source = "core/src/tools/handlers/tool_search.rs"; line = 719;
      end_line = 719;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"mode\".to_string()]" };
    { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 102;
      end_line = 102;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"query\".to_string()]" };
    { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 154;
      end_line = 154;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"query\".to_string()]" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 260;
      end_line = 265;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![FunctionCallOutputContentItem::InputImage { ima\
      ge: ImageReference::Inline { image_url: self.image_u\
      rl.clone(), }, detail: Some(self.image_detail), }]" };
    { source = "core/src/tools/handlers/view_image.rs"; line = 399;
      end_line = 402;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![FileSystemSandboxEntry::new( image_cwd.into(), \
      FileSystemAccessMode::Read, )]" };
    { source = "core/src/tools/handlers/view_image_spec.rs"; line = 25;
      end_line = 25;
      element_count = 2;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![json!(\"high\"), json!(\"original\")]" };
    { source = "core/src/tools/handlers/view_image_spec.rs"; line = 45;
      end_line = 45;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"path\".to_string()]" };
    { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 111;
      end_line = 111;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![\"environment_id\".to_string()]" };
    { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 77;
      end_line = 77;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![agent_id]" };
    { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 126;
      end_line = 126;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![agent_id]" };
    { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 127;
      end_line = 131;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![CollabAgentRef { thread_id: agent_id, agent_nic\
      kname: receiver_agent.agent_nickname, agent_role: re\
      ceiver_agent.agent_role, }]" };
    { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 77;
      end_line = 77;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![receiver_thread_id]" };
    { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 78;
      end_line = 82;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![CollabAgentRef { thread_id: receiver_thread_id,\
       agent_nickname: receiver_agent.agent_nickname.clone\
      (), agent_role: receiver_agent.agent_role.clone(), }\
      ]" };
    { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 127;
      end_line = 127;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![receiver_thread_id]" };
    { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 128;
      end_line = 132;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![CollabAgentRef { thread_id: receiver_thread_id,\
       agent_nickname: receiver_agent.agent_nickname, agen\
      t_role: receiver_agent.agent_role, }]" };
    { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 100;
      end_line = 100;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![receiver_thread_id]" };
    { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 139;
      end_line = 139;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![receiver_thread_id]" };
    { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 140;
      end_line = 144;
      element_count = 1;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![CollabAgentRef { thread_id: receiver_thread_id,\
       agent_nickname: receiver_agent.agent_nickname, agen\
      t_role: receiver_agent.agent_role, }]" };
    { source = "core/src/tools/handlers/multi_agents_v2/analytics.rs"; line = 41;
      end_line = 41;
      element_count = 1;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![thread_id]" };
    { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 55;
      end_line = 55;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![*thread_id]" };
    { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 401;
      end_line = 401;
      element_count = 1;
      form = "list";
      context = "statement";
      reference = false;
      text = "vec![(key, mode.to_string())]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 510;
      end_line = 514;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ shell_path.to_string(), wrapper_flag.to_string\
      (), rewritten_script, ]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 650;
      end_line = 654;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"powershell.exe\".to_string(), \"-Command\".t\
      o_string(), \"Write-Output ok\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 666;
      end_line = 671;
      element_count = 4;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ \"powershell.exe\".to_string(), \"-NoProfile\"\
      .to_string(), \"-Command\".to_string(), \"Write-Outp\
      ut ok\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 677;
      end_line = 681;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"powershell.exe\".to_string(), \"-EncodedComm\
      and\".to_string(), \"VwByAGkAdABlAC0ATwB1AHQAcAB1AHQ\
      AIABvAGsA\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 693;
      end_line = 698;
      element_count = 4;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![ \"powershell.exe\".to_string(), \"-NoProfile\"\
      .to_string(), \"-EncodedCommand\".to_string(), \"VwB\
      yAGkAdABlAC0ATwB1AHQAcAB1AHQAIABvAGsA\".to_string(),\
       ]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 705;
      end_line = 710;
      element_count = 4;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"pwsh.exe\".to_string(), \"-NoProfile\".to_st\
      ring(), \"-Command\".to_string(), \"Write-Output ok\
      \".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 725;
      end_line = 730;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ r\"C:\\Program Files\\WindowsApps\\Microsoft.P\
      owerShell_7.6.4.0_x64__8wekyb3d8bbwe\\pwsh.exe\" .to\
      _string(), \"-Command\".to_string(), \"Write-Output \
      ok\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 746;
      end_line = 751;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ r\"C:\\Program Files\\WindowsApps\\Microsoft.P\
      owerShell_7.6.4.0_x64__8wekyb3d8bbwe\\pwsh.exe\" .to\
      _string(), \"-Command\".to_string(), \"Write-Output \
      ok\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 767;
      end_line = 771;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ \"/bin/bash\".to_string(), \"-lc\".to_string()\
      , \"echo ok\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 789;
      end_line = 794;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ r\"C:\\Program Files\\WindowsApps\\Microsoft.P\
      owerShell_7.6.4.0_x64__8wekyb3d8bbwe\\pwsh.exe\" .to\
      _string(), \"-Command\".to_string(), \"Write-Output \
      ok\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 813;
      end_line = 813;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![fallback_path.to_string_lossy().to_string()]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 826;
      end_line = 831;
      element_count = 3;
      form = "list";
      context = "binding-or-assignment";
      reference = false;
      text = "vec![ r\"C:\\Program Files\\WindowsApps\\Microsoft.P\
      owerShell_7.6.4.0_x64__8wekyb3d8bbwe\\pwsh.exe\" .to\
      _string(), \"-Command\".to_string(), \"Write-Output \
      ok\".to_string(), ]" };
    { source = "core/src/tools/runtimes/mod.rs"; line = 852;
      end_line = 852;
      element_count = 1;
      form = "list";
      context = "call-argument";
      reference = false;
      text = "vec![command[0].clone()]" };
    { source = "core/src/tools/runtimes/unified_exec.rs"; line = 846;
      end_line = 846;
      element_count = 3;
      form = "list";
      context = "field";
      reference = false;
      text = "vec![\"zsh\".to_string(), \"-c\".to_string(), \"echo\
       hi\".to_string()]" };
  ]
