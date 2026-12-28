(* Completeness deepening round 47 (2026-12-25, tools
   line): body-level remaining conversion-constructor
   let bindings [let <pat> = <Path>::from..(<args>);]
   (490 occurrences over 17 of the 18 owning crates;
   see codex_body_let_from_conversion_semantics for
   the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the core (core/tools + core/unified_exec) share: 196 occurrences
   (test-file 127; core/tools 177, core/unified_exec 19)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] /
   [mut-ident] / [tuple] / [struct-pattern]),
   ctor_kind (the conversion family of the
   [::from..] head), context (what immediately
   precedes the binding), terminator ([semicolon])
   and binding text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  ococ overlap: OCaml conversions are plain
   functions with no [From] trait or [::from..]
   constructor convention to transcribe, registered
   only, no replacement. *)

open Codex_body_let_from_conversion_semantics

let bodied_occurrences = 196

let all_occurrences : let_from_conversion list = [
  { source = "core/src/tools/approvals.rs"; line = 752; end_line = 752;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let action = crate::guardian::from_approval_action(action, &co\
      ntext);" };
  { source = "core/src/tools/approvals_tests.rs"; line = 115; end_line = 117;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let cwd = PathUri::from_abs_path(&AbsolutePathBuf::try_from(Pa\
      thBuf::from( std::ffi::OsString::from_vec(b\"/tmp/non-utf8-\\x\
      e9\".to_vec()), ))?);" };
  { source = "core/src/tools/approvals_tests.rs"; line = 129; end_line = 129;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut review_context = GuardianReviewContext::from(&turn);" };
  { source = "core/src/tools/approvals_tests.rs"; line = 218; end_line = 218;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut review_context = GuardianReviewContext::from(&turn);" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 419; end_line = 419;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let call_id = ToolCallId::from(format!(\"{PUBLIC_TOOL_NAME}-{}\
      \", uuid::Uuid::new_v4()));" };
  { source = "core/src/tools/code_mode/execute_handler.rs"; line = 130; end_line = 130;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let model_messages = ResolvedModelMessages::from_model(&step_c\
      ontext.settings.model_info);" };
  { source = "core/src/tools/code_mode/output_tests.rs"; line = 48; end_line = 48;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = FunctionToolOutput::from_content(expected_conte\
      nt, Some(false));" };
  { source = "core/src/tools/code_mode/wait_spec.rs"; line = 10; end_line = 33;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"cell_id\".to_string(), J\
      sonSchema::string(Some(\"Identifier of the running exec cell.\
      \".to_string())), ), ( \"yield_time_ms\".to_string(), JsonSche\
      ma::number(Some( \"Wait before yielding more output. Defaults \
      to 10000 ms.\".to_string(), )), ), ( \"max_tokens\".to_string(\
      ), JsonSchema::number(Some( \"Output token budget for this wai\
      t call. Defaults to 10000 tokens.\".to_string(), )), ), ( \"te\
      rminate\".to_string(), JsonSchema::boolean(Some( \"True stops \
      the running exec cell; false or omitted waits for output.\".to\
      _string(), )), ), ]);" };
  { source = "core/src/tools/context_tests.rs"; line = 16; end_line = 17;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = FunctionToolOutput::from_text(\"patched\".to_st\
      ring(), Some(true)) .to_response_item(\"call-42\", &payload);" };
  { source = "core/src/tools/context_tests.rs"; line = 37; end_line = 38;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = FunctionToolOutput::from_text(\"ok\".to_string(\
      ), Some(true)) .to_response_item(\"fn-1\", &payload);" };
  { source = "core/src/tools/context_tests.rs"; line = 392; end_line = 409;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = FunctionToolOutput::from_content( vec![ Functio\
      nCallOutputContentItem::InputText { text: \"line 1\".to_string\
      (), }, FunctionCallOutputContentItem::InputImage { image: Imag\
      eReference::Inline { image_url: Arc::from(\"data:image/png;bas\
      e64,AAA\"), }, detail: Some(DEFAULT_IMAGE_DETAIL), }, Function\
      CallOutputContentItem::InputText { text: \"line 2\".to_string(\
      ), }, ], Some(true), ) .to_response_item(\"call-99\", &payload\
      );" };
  { source = "core/src/tools/context_tests.rs"; line = 493; end_line = 498;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let output = FunctionToolOutput::from_content( vec![FunctionCa\
      llOutputContentItem::InputText { text: \"preview\".to_string()\
      , }], Some(true), );" };
  { source = "core/src/tools/events.rs"; line = 665; end_line = 665;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(dir.path()).expect(\"\
      absolute cwd\");" };
  { source = "core/src/tools/events.rs"; line = 755; end_line = 755;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(dir.path()).expect(\"\
      absolute cwd\");" };
  { source = "core/src/tools/events.rs"; line = 812; end_line = 812;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(dir.path()).expect(\"\
      absolute cwd\");" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 113; end_line = 113;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut body = ToolResultBody::from_mcp_result(result)?;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 443; end_line = 447;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ordinary_code = ResponseItem::from(ResponseInputItem::Cust\
      omToolCallOutput { call_id: \"exec\".to_string(), name: None, \
      output: FunctionCallOutputPayload::from_text(\"ordinary result\
      \".to_string()), });" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 600; end_line = 603;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut resource_only_output = ResponseItem::from(ResponseInpu\
      tItem::FunctionCallOutput { call_id: \"resource-only\".to_stri\
      ng(), output: FunctionCallOutputPayload::from_text(\"ordinary \
      result\".to_string()), });" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1394; end_line = 1398;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let malformed_search = serde_json::from_value(json!({ \"type\"\
      : \"tool_search_call\", \"call_id\": \"reused\", \"execution\"\
      : \"client\", \"arguments\": {\"query\": 42}, })) .expect(\"to\
      ol search response item\");" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1492; end_line = 1492;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "block-head"; terminator = "semicolon";
    text = "let result = serde_json::from_value(result).unwrap();" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 113; end_line = 114;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager = AuthManager::from_auth_for_testing(CodexAuth::cr\
      eate_dummy_chatgpt_auth_for_testing());" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 144; end_line = 147;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = serde_json::from_value(json!({ \"content\": [{\"t\
      ype\": \"text\", \"text\": \"x\".repeat(600 * 1024)}] })) .unw\
      rap();" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 241; end_line = 241;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = serde_json::from_value(body.clone())?;" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 298; end_line = 298;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let other_manager = AuthManager::from_auth_for_testing(manager\
      .auth_cached().unwrap());" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 378; end_line = 378;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let index = usize::from(item.id() == Some(&ids[1]));" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 86; end_line = 86;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = ApplyPatchToolOutput::from_text(\"Success. Update\
      d files.\".to_string());" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 253; end_line = 253;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_abs_path(&cwd);" };
  { source = "core/src/tools/handlers/dynamic.rs"; line = 357; end_line = 357;
    pattern_kind = "tuple"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (output, content_items) = DynamicToolOutput::from_response\
      (response);" };
  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 82; end_line = 86;
    pattern_kind = "tuple"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (output, items) = DynamicToolOutput::from_response(Dynamic\
      ToolCallResult::StructuredContent { structured_content: fields\
      .clone(), success: true, });" };
  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 115; end_line = 118;
    pattern_kind = "tuple"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (output, _) = DynamicToolOutput::from_response(DynamicTool\
      CallResult::StructuredContent { structured_content: Value::Str\
      ing(text), success: true, });" };
  { source = "core/src/tools/handlers/mcp_resource_spec.rs"; line = 45; end_line = 59;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"server\".to_string(), Js\
      onSchema::string(Some( \"MCP server name. Omit to list resourc\
      es from every configured server.\".to_string(), )), ), ( \"cur\
      sor\".to_string(), JsonSchema::string(Some( \"Opaque cursor fr\
      om a previous list_mcp_resources call; omit for the first page\
      .\" .to_string(), )), ), ]);" };
  { source = "core/src/tools/handlers/mcp_resource_spec.rs"; line = 81; end_line = 96;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"server\".to_string(), Js\
      onSchema::string(Some( \"MCP server name. Omit to list resourc\
      e templates from every configured server.\" .to_string(), )), \
      ), ( \"cursor\".to_string(), JsonSchema::string(Some( \"Opaque\
       cursor from a previous list_mcp_resource_templates call; omit\
       for the first page.\" .to_string(), )), ), ]);" };
  { source = "core/src/tools/handlers/mcp_resource_spec.rs"; line = 130; end_line = 136;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"server\".to_string(), Js\
      onSchema::string(Some(server.to_string())), ), (\"uri\".to_str\
      ing(), JsonSchema::string(Some(uri.to_string()))), ]);" };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 33; end_line = 37;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let payload = ListResourcesPayload::from_single_server( &McpSe\
      rverKey::unscoped(\"srv\"), result, McpServerExposure::Legacy,\
       );" };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 59; end_line = 65;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let payload = ListResourcesPayload::from_all_servers( McpResou\
      rceListing { by_server: map, deferred_servers: Vec::new(), }, \
      McpServerExposure::Legacy, );" };
  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 158; end_line = 168;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let payload = ListResourceTemplatesPayload::from_all_servers( \
      McpResourceListing { by_server: templates_by_server, deferred_\
      servers: vec![ McpServerKey::unscoped(\"shared\"), McpServerKe\
      y::in_environment(\"env-a\", \"docs\"), McpServerKey::in_envir\
      onment(\"env-b\", \"docs\"), ], }, McpServerExposure::Environm\
      entQualified, );" };
  { source = "core/src/tools/handlers/mod.rs"; line = 487; end_line = 487;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(cwd.path()).expect(\"\
      cwd URI\");" };
  { source = "core/src/tools/handlers/mod.rs"; line = 511; end_line = 511;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(cwd.path()).expect(\"\
      cwd URI\");" };
  { source = "core/src/tools/handlers/mod.rs"; line = 588; end_line = 588;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd_uri = PathUri::from_host_native_path(cwd.path()).expec\
      t(\"cwd URI\");" };
  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 46; end_line = 48;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let receiver_thread_id = ThreadId::from_string(&args.id).map_e\
      rr(|err| { FunctionCallError::RespondToModel(format!(\"invalid\
       agent id {}: {err:?}\", args.id)) })?;" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 188; end_line = 208;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"target\".to_string(), Js\
      onSchema::string(Some(\"Agent id to message (from spawn_agent)\
      .\".to_string())), ), ( \"message\".to_string(), JsonSchema::s\
      tring(Some( \"Legacy plain-text message to send to the agent. \
      Use either message or items.\" .to_string(), )), ), (\"items\"\
      .to_string(), create_collab_input_items_schema()), ( \"interru\
      pt\".to_string(), JsonSchema::boolean(Some( \"True interrupts \
      the current task and handles this message immediately; false o\
      r omitted queues it.\" .to_string(), )), ), ]);" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 226; end_line = 240;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"target\".to_string(), Js\
      onSchema::string(Some( \"Relative or canonical task name to me\
      ssage (from spawn_agent).\".to_string(), )), ), ( \"message\".\
      to_string(), JsonSchema::string(Some( \"Message text to queue \
      on the target agent.\".to_string(), )) .with_encrypted(), ), ]\
      );" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 258; end_line = 273;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"target\".to_string(), Js\
      onSchema::string(Some( \"Agent id or canonical task name to se\
      nd a follow-up task to (from spawn_agent).\" .to_string(), )),\
       ), ( \"message\".to_string(), JsonSchema::string(Some( \"Mess\
      age text to send to the target agent.\".to_string(), )) .with_\
      encrypted(), ), ]);" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 287; end_line = 290;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([( \"id\".to_string(), JsonSch\
      ema::string(Some(\"Agent id to resume.\".to_string())), )]);" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 337; end_line = 343;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([( \"path_prefix\".to_string()\
      , JsonSchema::string(Some( \"Task-path prefix filter without a\
       trailing slash. Omit to list all live agents.\" .to_string(),\
       )), )]);" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 358; end_line = 361;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([( \"target\".to_string(), Jso\
      nSchema::string(Some(\"Agent id to close (from spawn_agent).\"\
      .to_string())), )]);" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 383; end_line = 388;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([( \"target\".to_string(), Jso\
      nSchema::string(Some( \"Relative or canonical task name of the\
       worker to stop.\".to_string(), )), )]);" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 401; end_line = 406;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([( \"target\".to_string(), Jso\
      nSchema::string(Some( \"Agent id or canonical task name to int\
      errupt (from spawn_agent).\".to_string(), )), )]);" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 610; end_line = 641;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"type\".to_string(), Json\
      Schema::string(Some( \"Input item type: text, image, local_ima\
      ge, audio, local_audio, skill, or mention.\" .to_string(), )),\
       ), ( \"text\".to_string(), JsonSchema::string(Some(\"Text con\
      tent when type is text.\".to_string())), ), ( \"image_url\".to\
      _string(), JsonSchema::string(Some(\"Image URL when type is im\
      age.\".to_string())), ), ( \"audio_url\".to_string(), JsonSche\
      ma::string(Some(\"Audio data URL when type is audio.\".to_stri\
      ng())), ), ( \"path\".to_string(), JsonSchema::string(Some( \"\
      Path when type is local_image/local_audio/skill, or structured\
       mention target such as app://<connector-id> or plugin://<plug\
      in-name>@<marketplace-name> when type is mention.\" .to_string\
      (), )), ), ( \"name\".to_string(), JsonSchema::string(Some(\"D\
      isplay name when type is skill or mention.\".to_string())), ),\
       ]);" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 934; end_line = 952;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"targets\".to_string(), J\
      sonSchema::array( JsonSchema::string( None), Some( \"Agent ids\
       to wait on. Pass multiple ids to wait for whichever finishes \
      first.\" .to_string(), ), ), ), ( \"timeout_ms\".to_string(), \
      JsonSchema::number(Some(format!( \"Timeout in milliseconds. De\
      faults to {}, min {}, max {}. Prefer longer waits (minutes) to\
       avoid busy polling.\", options.default_timeout_ms, options.mi\
      n_timeout_ms, options.max_timeout_ms, ))), ), ]);" };
  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 962; end_line = 968;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([( \"timeout_ms\".to_string(),\
       JsonSchema::number(Some(format!( \"Timeout in milliseconds. D\
      efaults to {}, min {}, max {}.\", options.default_timeout_ms, \
      options.min_timeout_ms, options.max_timeout_ms, ))), )]);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1621; end_line = 1621;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let researcher_path = AgentPath::from_string(\"/root/researche\
      r\".to_string()).expect(\"path\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1622; end_line = 1622;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let worker_path = AgentPath::from_string(\"/root/researcher/wo\
      rker\".to_string()).expect(\"path\");" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2361; end_line = 2365;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_permission_profile = PermissionProfile::from_runt\
      ime_permissions_with_enforcement( expected_profile.enforcement\
      (), &expected_file_system_sandbox_policy, expected_network_san\
      dbox_policy, );" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3387; end_line = 3392;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut items = std::iter::from_fn(|| events.try_recv().ok()).\
      filter_map(|event| match event.msg { EventMsg::ItemStarted(eve\
      nt) => Some(event.item), EventMsg::ItemCompleted(event) => Som\
      e(event.item), _ => None, });" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4440; end_line = 4440;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let auth_manager = AuthManager::from_auth_for_testing(CodexAut\
      h::from_api_key(\"dummy\"));" };
  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 189; end_line = 189;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let task_name = String::from(new_agent_path);" };
  { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; line = 108; end_line = 108;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = WaitAgentResult::from_outcome(outcome, requested_\
      timeout_ms, timeout_ms);" };
  { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 37; end_line = 37;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = AbsolutePathBuf::from_absolute_path(cwd.path()).exp\
      ect(\"absolute cwd\");" };
  { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 49; end_line = 49;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(cwd.path()).expect(\"\
      cwd URI\");" };
  { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 60; end_line = 60;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let root = AbsolutePathBuf::from_absolute_path(cwd.path()).exp\
      ect(\"absolute cwd\");" };
  { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 65; end_line = 65;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(cwd.path()).expect(\"\
      cwd URI\");" };
  { source = "core/src/tools/handlers/permission_preapproval_tests.rs"; line = 91; end_line = 91;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = PathUri::from_host_native_path(cwd.path()).expect(\"\
      cwd URI\");" };
  { source = "core/src/tools/handlers/plan.rs"; line = 35; end_line = 35;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let mut output = FunctionCallOutputPayload::from_text(PLAN_UPD\
      ATED_MESSAGE.to_string());" };
  { source = "core/src/tools/handlers/plan_spec.rs"; line = 8; end_line = 20;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let plan_item_properties = BTreeMap::from([ ( \"step\".to_stri\
      ng(), JsonSchema::string(Some(\"Task step text.\".to_string())\
      ), ), ( \"status\".to_string(), JsonSchema::string_enum( vec![\
      json!(\"pending\"), json!(\"in_progress\"), json!(\"completed\
      \")], Some(\"Step status.\".to_string()), ), ), ]);" };
  { source = "core/src/tools/handlers/plan_spec.rs"; line = 22; end_line = 40;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"explanation\".to_string(\
      ), JsonSchema::string(Some( \"Optional explanation for this pl\
      an update.\".to_string(), )), ), ( \"plan\".to_string(), JsonS\
      chema::array( JsonSchema::object( plan_item_properties, Some(v\
      ec![\"step\".to_string(), \"status\".to_string()]), Some(false\
      .into()), ), Some(\"The list of steps\".to_string()), ), ), ])\
      ;" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 253; end_line = 255;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path = LegacyAppPathString::from_string(path) .resolve_aga\
      inst(cwd, context.user_home_dir) .map_err(|err| FunctionCallEr\
      ror::RespondToModel(err.to_string()))?;" };
  { source = "core/src/tools/handlers/request_permissions.rs"; line = 261; end_line = 262;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let path = LegacyAppPathString::from_path_uri(&path, conventio\
      n) .map_err(|err| FunctionCallError::RespondToModel(err.to_str\
      ing()))?;" };
  { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 63; end_line = 63;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([(\"questions\".to_string(), q\
      uestions)]);" };
  { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 53; end_line = 64;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let option_props = BTreeMap::from([ ( \"label\".to_string(), J\
      sonSchema::string(Some(\"User-facing label (1-5 words).\".to_s\
      tring())), ), ( \"description\".to_string(), JsonSchema::strin\
      g(Some( \"One short sentence explaining impact/tradeoff if sel\
      ected.\".to_string(), )), ), ]);" };
  { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 75; end_line = 95;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let question_props = BTreeMap::from([ ( \"id\".to_string(), Js\
      onSchema::string(Some( \"Stable identifier for mapping answers\
       (snake_case).\".to_string(), )), ), ( \"header\".to_string(),\
       JsonSchema::string(Some( \"Short header label shown in the UI\
       (12 or fewer chars).\".to_string(), )), ), ( \"question\".to_\
      string(), JsonSchema::string(Some( \"Single-sentence prompt sh\
      own to the user.\".to_string(), )), ), (\"options\".to_string(\
      ), options_schema), ]);" };
  { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([(\"questions\".to_string(), q\
      uestions_schema)]);" };
  { source = "core/src/tools/handlers/send_message_to_user_async.rs"; line = 58; end_line = 63;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([( \"message\".to_string(), Js\
      onSchema::string(Some( \"The concise question or update to sen\
      d to the user.\".to_string(), )), )]);" };
  { source = "core/src/tools/handlers/shell_spec.rs"; line = 41; end_line = 64;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut properties = BTreeMap::from([ ( \"cmd\".to_string(), J\
      sonSchema::string(Some(\"Shell command to execute.\".to_string\
      ())), ), ( \"workdir\".to_string(), JsonSchema::string(Some( \
      \"Working directory for the command. Defaults to the turn cwd.\
      \".to_string(), )), ), ( \"tty\".to_string(), JsonSchema::bool\
      ean(Some( \"True allocates a PTY for the command; false or omi\
      tted uses plain pipes.\" .to_string(), )), ), ( \"yield_time_m\
      s\".to_string(), JsonSchema::number(Some(yield_time_ms_descrip\
      tion.to_string())), ), (\"max_output_tokens\".to_string(), con\
      text.max_output_tokens()), ]);" };
  { source = "core/src/tools/handlers/shell_spec.rs"; line = 115; end_line = 135;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"session_id\".to_string()\
      , JsonSchema::number(Some( \"Identifier of the running unified\
       exec session.\".to_string(), )), ), ( \"chars\".to_string(), \
      JsonSchema::string(Some( \"Bytes to write to stdin. Defaults t\
      o empty, which polls without writing.\".to_string(), )), ), ( \
      \"yield_time_ms\".to_string(), JsonSchema::number(Some( \"Wait\
       before yielding output. Non-empty writes default to 250 ms an\
      d cap at 30000 ms; empty polls wait 5000-300000 ms by default.\
      \".to_string(), )), ), (\"max_output_tokens\".to_string(), con\
      text.max_output_tokens()), ]);" };
  { source = "core/src/tools/handlers/shell_spec.rs"; line = 168; end_line = 180;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"reason\".to_string(), Js\
      onSchema::string(Some( \"Optional short explanation for why ad\
      ditional permissions are needed.\".to_string(), )), ), ( \"env\
      ironment_id\".to_string(), JsonSchema::string(Some(id_descript\
      ion.to_string())), ), (\"permissions\".to_string(), permission\
      _profile_schema()), ]);" };
  { source = "core/src/tools/handlers/shell_spec.rs"; line = 251; end_line = 271;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut properties = BTreeMap::from([ ( \"sandbox_permissions\
      \".to_string(), JsonSchema::string_enum( sandbox_permission_va\
      lues, Some(sandbox_permissions_description.to_string()), ), ),\
       ( \"justification\".to_string(), JsonSchema::string(Some( \"U\
      ser-facing approval question for `require_escalated`; omit oth\
      erwise.\".to_string(), )), ), ( \"prefix_rule\".to_string(), J\
      sonSchema::array(JsonSchema::string( None), Some( r#\"Reusable\
       approval prefix for `cmd`, only with `sandbox_permissions: \"\
      require_escalated\"`; for example [\"git\", \"pull\"].\"#.to_s\
      tring(), )), ), ]);" };
  { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 36; end_line = 81;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut properties = BTreeMap::from([ ( \"cmd\".to_string(), J\
      sonSchema::string(Some(\"Shell command to execute.\".to_string\
      ())), ), ( \"workdir\".to_string(), JsonSchema::string(Some( \
      \"Working directory for the command. Defaults to the turn cwd.\
      \" .to_string(), )), ), ( \"shell\".to_string(), JsonSchema::s\
      tring(Some( \"Shell binary to launch. Defaults to the user's d\
      efault shell.\".to_string(), )), ), ( \"tty\".to_string(), Jso\
      nSchema::boolean(Some( \"True allocates a PTY for the command;\
       false or omitted uses plain pipes.\" .to_string(), )), ), ( \
      \"yield_time_ms\".to_string(), JsonSchema::number(Some(yield_t\
      ime_ms_description.to_string())), ), ( \"max_output_tokens\".t\
      o_string(), JsonSchema::number(Some( \"Output token budget. De\
      faults to 10000 tokens; larger requests may be capped by polic\
      y.\".to_string(), )), ), ( \"login\".to_string(), JsonSchema::\
      boolean(Some( if crate::shell::default_user_shell().shell_type\
       == crate::shell::ShellType::PowerShell { \"Login-shell startu\
      p. In PowerShell, false skips profiles. Keep them enabled for \
      profile-defined commands, even unattended. Omit to inherit.\" \
      } else { \"Request login-shell startup. Omit to inherit.\" }.t\
      o_string(), )), ), ]);" };
  { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 130; end_line = 155;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"session_id\".to_string()\
      , JsonSchema::number(Some( \"Identifier of the running unified\
       exec session.\".to_string(), )), ), ( \"chars\".to_string(), \
      JsonSchema::string(Some( \"Bytes to write to stdin. Defaults t\
      o empty, which polls without writing.\".to_string(), )), ), ( \
      \"yield_time_ms\".to_string(), JsonSchema::number(Some( \"Wait\
       before yielding output. Non-empty writes default to 250 ms an\
      d cap at 30000 ms; empty polls wait 5000-300000 ms by default.\
      \".to_string(), )), ), ( \"max_output_tokens\".to_string(), Js\
      onSchema::number(Some( \"Output token budget. Defaults to 1000\
      0 tokens; larger requests may be capped by policy.\".to_string\
      (), )), ), ]);" };
  { source = "core/src/tools/handlers/shell_spec_tests.rs"; line = 184; end_line = 198;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"reason\".to_string(), Js\
      onSchema::string(Some( \"Optional short explanation for why ad\
      ditional permissions are needed.\".to_string(), )), ), ( \"env\
      ironment_id\".to_string(), JsonSchema::string(Some( \"ID from \
      <environment_context>. Required when more than one environment\
       is attached.\".to_string(), )), ), (\"permissions\".to_string\
      (), permission_profile_schema()), ]);" };
  { source = "core/src/tools/handlers/sleep.rs"; line = 40; end_line = 45;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([( \"duration_ms\".to_string()\
      , JsonSchema::number(Some(format!( \"How long to sleep in mill\
      iseconds. Must be between 1 and {MAX_SLEEP_DURATION_MS}.\" )))\
      , )]);" };
  { source = "core/src/tools/handlers/test_sync.rs"; line = 181; end_line = 181;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let timeout = Duration::from_millis(args.timeout_ms);" };
  { source = "core/src/tools/handlers/test_sync_spec.rs"; line = 7; end_line = 26;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let barrier_properties = BTreeMap::from([ ( \"id\".to_string()\
      , JsonSchema::string(Some( \"Identifier shared by concurrent c\
      alls that should rendezvous\".to_string(), )), ), ( \"particip\
      ants\".to_string(), JsonSchema::number(Some( \"Number of tool \
      calls that must arrive before the barrier opens\".to_string(),\
       )), ), ( \"timeout_ms\".to_string(), JsonSchema::number(Some(\
       \"Maximum barrier wait in milliseconds. Defaults to 1000.\".t\
      o_string(), )), ), ]);" };
  { source = "core/src/tools/handlers/test_sync_spec.rs"; line = 28; end_line = 56;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"sleep_before_ms\".to_str\
      ing(), JsonSchema::number(Some( \"Delay before any other actio\
      n. Defaults to no delay.\".to_string(), )), ), ( \"sleep_after\
      _ms\".to_string(), JsonSchema::number(Some( \"Delay after comp\
      leting the barrier. Defaults to no delay.\".to_string(), )), )\
      , ( \"barrier\".to_string(), JsonSchema::object( barrier_prope\
      rties, Some(vec![\"id\".to_string(), \"participants\".to_strin\
      g()]), Some(false.into()), ), ), ( \"wait_for_git_enrichment\"\
      .to_string(), JsonSchema::boolean(Some( \"Wait for Git enrichm\
      ent for the current turn to finish, subject to a timeout.\" .t\
      o_string(), )), ), ]);" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 262; end_line = 262;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let model_messages = ResolvedModelMessages::from_model(&step_c\
      ontext.settings.model_info);" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 540; end_line = 548;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = ToolRouter::from_parts( registry, Vec::new(), cod\
      ex_protocol::openai_models::ToolMode::Direct, Default::default\
      (), None, None, &[], );" };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 21; end_line = 32;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let properties = BTreeMap::from([ ( \"query\".to_string(), Jso\
      nSchema::string(Some(\"Search query for deferred tools.\".to_s\
      tring())), ), ( \"limit\".to_string(), JsonSchema::number(Some\
      (format!( \"Maximum number of tools to return. Defaults to {de\
      fault_limit}.\" ))), ), ]);" };
  { source = "core/src/tools/handlers/tool_search_spec.rs"; line = 59; end_line = 59;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let separator_bytes = usize::from(!rendered.is_empty());" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 177; end_line = 177;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path_dir = PathUri::from_host_native_path(temp_dir.path().\
      join(\"codex-path\"))?;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 337; end_line = 341;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let image = ImageBuffer::from_pixel( 1, 1, Rgba([255u8, 0, 0, \
      255]), );" };
  { source = "core/src/tools/handlers/view_image_spec.rs"; line = 17; end_line = 20;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let mut properties = BTreeMap::from([( \"path\".to_string(), J\
      sonSchema::string(Some(\"Local filesystem path to an image fil\
      e.\".to_string())), )]);" };
  { source = "core/src/tools/native_tool_review.rs"; line = 63; end_line = 63;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let context = GuardianReviewContext::from(&invocation.step_con\
      text);" };
  { source = "core/src/tools/network_approval.rs"; line = 803; end_line = 803;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = HostApprovalKey::from_request(&request, protocol, en\
      vironment_id.clone());" };
  { source = "core/src/tools/network_approval.rs"; line = 865; end_line = 870;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let review_context = GuardianReviewContext::from_resolved_sett\
      ings( Arc::clone(&turn_context), &settings, review_environment\
      s, reviewed_action_root_turn_id, );" };
  { source = "core/src/tools/network_approval.rs"; line = 1338; end_line = 1340;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let executor_os = Platform::from_platform_os( environment.and_\
      then(|environment| environment.executor_platform_os.as_deref()\
      ), );" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 119; end_line = 120;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = HostApprovalKey::from_request(&request, NetworkAppro\
      valProtocol::Http, \"local\".to_string());" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 186; end_line = 186;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let waker = Waker::from(Arc::clone(&wakes));" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 187; end_line = 187;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cx = Context::from_waker(&waker);" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 574; end_line = 574;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let waker = Waker::from(Arc::clone(&wakes));" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 575; end_line = 575;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cx = Context::from_waker(&waker);" };
  { source = "core/src/tools/parallel.rs"; line = 794; end_line = 794;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let logs = String::from_utf8(buffer.lock().unwrap().clone()).u\
      nwrap();" };
  { source = "core/src/tools/parallel.rs"; line = 955; end_line = 960;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let logs = String::from_utf8( buffer .lock() .unwrap_or_else(s\
      td::sync::PoisonError::into_inner) .clone(), )?;" };
  { source = "core/src/tools/registry_tests.rs"; line = 250; end_line = 251;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let registry = ToolRegistry::from_tools([Arc::clone(&plain_han\
      dler), Arc::clone(&namespaced_handler)]);" };
  { source = "core/src/tools/registry_tests.rs"; line = 302; end_line = 302;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut registry = ToolRegistry::from_tools([Arc::clone(&winne\
      r)]);" };
  { source = "core/src/tools/registry_tests.rs"; line = 336; end_line = 336;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut registry = ToolRegistry::from_tools([Arc::clone(&first\
      _handler)]);" };
  { source = "core/src/tools/registry_tests.rs"; line = 420; end_line = 420;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut registry = ToolRegistry::from_tools([trusted]);" };
  { source = "core/src/tools/registry_tests.rs"; line = 430; end_line = 432;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut registry = ToolRegistry::from_tools([handler(codex_too\
      ls::ToolName::namespaced( \"first\", \"lookup\", ))]);" };
  { source = "core/src/tools/registry_tests.rs"; line = 469; end_line = 469;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut registry = ToolRegistry::from_tools([plain_handler]);" };
  { source = "core/src/tools/registry_tests.rs"; line = 558; end_line = 559;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = crate::tools::context::FunctionToolOutput::from_t\
      ext(\"echoed\".to_string(), Some(true));" };
  { source = "core/src/tools/registry_tests.rs"; line = 928; end_line = 928;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = crate::tools::context::FunctionToolOutput::from_t\
      ext(\"ok\".to_string(), Some(true));" };
  { source = "core/src/tools/registry_tests.rs"; line = 1194; end_line = 1194;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut registry = ToolRegistry::from_tools([ok_handler, faili\
      ng_handler, partial_handler]);" };
  { source = "core/src/tools/registry_tests.rs"; line = 1523; end_line = 1523;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deadline = Duration::from_secs(30);" };
  { source = "core/src/tools/router_tests.rs"; line = 405; end_line = 413;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = ToolRouter::from_parts( registry, Vec::new(), Too\
      lMode::Direct, BTreeMap::new(), None, None, &[], );" };
  { source = "core/src/tools/runtimes/apply_patch.rs"; line = 199; end_line = 199;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout = String::from_utf8_lossy(&stdout).into_owned();" };
  { source = "core/src/tools/runtimes/apply_patch.rs"; line = 200; end_line = 200;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stderr = String::from_utf8_lossy(&stderr).into_owned();" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 155; end_line = 155;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let path_uri = PathUri::from_abs_path(&path);" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 244; end_line = 244;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox_policy_cwd = PathUri::from_abs_path(&path);" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 272; end_line = 273;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_permissions = PermissionProfile::from_runtime_per\
      missions(&file_system_policy, network_policy);" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 312; end_line = 312;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox_policy_cwd = PathUri::from_abs_path(&path);" };
  { source = "core/src/tools/runtimes/mod.rs"; line = 795; end_line = 795;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let fallback_path = std::path::PathBuf::from(r\"C:\\Program Fi\
      les\\PowerShell\\7\\pwsh.exe\");" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 134; end_line = 134;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = AbsolutePathBuf::from_absolute_path(dir.path())?;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 161; end_line = 161;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = AbsolutePathBuf::from_absolute_path(dir.path())?;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 198; end_line = 198;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut env = HashMap::from([(\"CUSTOM_ENV\".to_string(), \"ke\
      pt\".to_string())]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 210; end_line = 210;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox_policy_cwd = PathUri::from_abs_path(&native_sandbo\
      x_policy_cwd);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 272; end_line = 278;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let env = HashMap::from([ (PROXY_ACTIVE_ENV_KEY.to_string(), \
      \"1\".to_string()), ( \"SSL_CERT_FILE\".to_string(), \"/tmp/cu\
      stom-ca.pem\".to_string(), ), ]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 291; end_line = 291;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let mut env = HashMap::from([(\"PATH\".to_string(), \"/usr/bin\
      :/bin\".to_string())]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 311; end_line = 314;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let mut env = HashMap::from([( \"PATH\".to_string(), \":/usr/b\
      in:/package/codex-path::/bin:\".to_string(), )]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 334; end_line = 334;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let mut env = HashMap::from([(\"PATH\".to_string(), \"/usr/bin\
      :/bin\".to_string())]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 353; end_line = 359;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let env = HashMap::from([ ( \"HTTP_PROXY\".to_string(), \"http\
      ://user.proxy:8080\".to_string(), ), (\"CUSTOM_ENV\".to_string\
      (), \"kept\".to_string()), ]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 517; end_line = 523;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env = HashMap::from([ ( CREDENTIAL_BROKER_ACTIVE_ENV_KEY.t\
      o_string(), \"1\".to_string(), ), (copy_key.clone(), \"dummy-o\
      penai-key\".to_string()), ]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 571; end_line = 572;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let explicit_env_overrides = HashMap::from([(\"TEST_ENV_SNAPSH\
      OT\".to_string(), \"worktree\".to_string())]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 611; end_line = 618;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env = HashMap::from([ (\"CODEX_THREAD_ID\".to_string(), \"\
      nested-thread\".to_string()), (\"CODEX_TOOL_CALL_ID\".to_strin\
      g(), \"nested-call\".to_string()), ( \"CODEX_VERSION\".to_stri\
      ng(), env!(\"CARGO_PKG_VERSION\").to_string(), ), ]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 656; end_line = 659;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env = HashMap::from([( CODEX_PERMISSION_PROFILE_ENV_VAR.to\
      _string(), \"current-profile\".to_string(), )]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 728; end_line = 731;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env = HashMap::from([( CODEX_APPLY_PATCH_PRESERVE_LINE_END\
      INGS_ENV_VAR.to_string(), \"1\".to_string(), )]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 866; end_line = 869;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut env = HashMap::from([( \"GH_TOKEN\".to_string(), \"ghp\
      _abcdefghijklmnopqrstuvwxyz0123456789\".to_string(), )]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 924; end_line = 937;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut env = HashMap::from([ ( \"OPENAI_API_KEY\".to_string()\
      , \"sk-proj-abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWX\
      YZ0123456789-_\".to_string(), ), ( \"AUTH_HEADER\".to_string()\
      , \"Bearer sk-proj-abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ\
      RSTUVWXYZ0123456789-_\" .to_string(), ), (\"GITHUB_TOKEN\".to_\
      string(), String::new()), (\"BASH_ENV\".to_string(), startup.d\
      isplay().to_string()), (\"ENV\".to_string(), startup.display()\
      .to_string()), ]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1394; end_line = 1394;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stdout = String::from_utf8_lossy(&output.stdout);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1719; end_line = 1719;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let explicit_env_overrides = HashMap::from([(\"PATH\".to_strin\
      g(), \"/worktree/bin\".to_string())]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1786; end_line = 1786;
    pattern_kind = "mut-ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut env = HashMap::from([(\"PATH\".to_string(), \"/worktre\
      e/bin\".to_string())]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1828; end_line = 1837;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let explicit_env_overrides = HashMap::from([ ( \"OPENAI_API_KE\
      Y\".to_string(), \"super-secret-value\".to_string(), ), ( \"op\
      enai_identity_token_file\".to_string(), \"/run/identity-token\
      \".to_string(), ), ]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1880; end_line = 1883;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let explicit_env_overrides = HashMap::from([( \"CODEX_TEST_UNS\
      ET_OVERRIDE\".to_string(), \"worktree-value\".to_string(), )])\
      ;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1905; end_line = 1905;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let env = HashMap::from([(copy_key.clone(), \"dummy-openai-key\
      \".to_string())]);" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 1980; end_line = 1980;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let unset_env = HashMap::from([(unset_marker_key.clone(), \"1\
      \".to_string())]);" };
  { source = "core/src/tools/sandboxing.rs"; line = 557; end_line = 559;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut exec_request = crate::sandboxing::ExecRequest::from_sa\
      ndbox_exec_request(request, options, &[]) .await?;" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 263; end_line = 266;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd = AbsolutePathBuf::from_absolute_path( dunce::canonica\
      lize(temp_dir.path()).expect(\"canonicalize sandbox workspace\
      \"), ) .expect(\"absolute sandbox workspace\");" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 269; end_line = 272;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let denied_path = AbsolutePathBuf::from_absolute_path( dunce::\
      canonicalize(denied_path.as_path()).expect(\"canonicalize deni\
      ed directory\"), ) .expect(\"absolute denied directory\");" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 296; end_line = 299;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let permissions = codex_protocol::models::PermissionProfile::f\
      rom_runtime_permissions( &file_system_policy, NetworkSandboxPo\
      licy::Restricted, );" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 300; end_line = 300;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let cwd_uri = PathUri::from_abs_path(&cwd);" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 473; end_line = 479;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let disabled_proxy = codex_network_proxy::RemoteNetworkProxyCo\
      nfig::from_effective_config( &codex_network_proxy::NetworkProx\
      yConfig { enabled: false, ..Default::default() }, ) .expect(\"\
      valid disabled proxy\");" };
  { source = "core/src/tools/spec_plan.rs"; line = 561; end_line = 561;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let model_messages = ResolvedModelMessages::from_model(model_i\
      nfo);" };
  { source = "core/src/tools/spec_plan.rs"; line = 788; end_line = 796;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = ToolRouter::from_parts( registry, model_visible_s\
      pecs, tool_mode, code_mode_tool_names, exec_definitions, tool_\
      namespaces_info, &child_management_tools, );" };
  { source = "core/src/tools/spec_plan.rs"; line = 1336; end_line = 1336;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let model_messages = ResolvedModelMessages::from_model(model_i\
      nfo);" };
  { source = "core/src/tools/spec_plan.rs"; line = 1587; end_line = 1587;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let messages = ResolvedModelMessages::from_model(context.model\
      _info).mcp_resources();" };
  { source = "core/src/tools/spec_plan.rs"; line = 1654; end_line = 1654;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let model_messages = ResolvedModelMessages::from_model(context\
      .model_info);" };
  { source = "core/src/tools/spec_plan.rs"; line = 1904; end_line = 1904;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "block-head"; terminator = "semicolon";
    text = "let model_messages = ResolvedModelMessages::from_model(context\
      .model_info);" };
  { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 107; end_line = 107;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let logs = String::from_utf8(buffer.lock().unwrap().clone()).u\
      nwrap();" };
  { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 154; end_line = 154;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let off = ToolPlanProbe::from_router(plan_with_model(&turn, tu\
      rn.model_info(), inputs()));" };
  { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 161; end_line = 161;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let on = ToolPlanProbe::from_router(plan_with_model(&turn, tur\
      n.model_info(), inputs()));" };
  { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 222; end_line = 228;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plan = ToolPlanProbe::from_router(ToolRouter::from_registr\
      y( &turn, turn.model_info(), registry, hosted, &Default::defau\
      lt(), ));" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 541; end_line = 547;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = ToolRouter::from_registry( &turn, turn.model_info\
      (), registry, hosted, &Default::default(), );" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 548; end_line = 548;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plan = ToolPlanProbe::from_router(router);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 829; end_line = 830;
    pattern_kind = "ident"; ctor_kind = "path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let secondary_workspace_root = codex_utils_path_uri::PathUri::\
      from_abs_path(&turn.config.cwd.join(\"secondary\"));" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1153; end_line = 1153;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plan = ToolPlanProbe::from_router(router);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1366; end_line = 1384;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plan = ToolPlanProbe::from_router(ToolRouter::from_registr\
      y( turn.as_ref(), turn.model_info(), build_core_tool_registry(\
       turn.as_ref(), turn.model_info(), &environments, mcp.as_ref()\
      , None, None, ), super::hosted_model_tool_specs( turn.as_ref()\
      , turn.model_info(), false, &[], ), &Default::default(), ));" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1531; end_line = 1537;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = ToolRouter::from_registry( &turn, turn.model_info\
      (), registry, Vec::new(), &Default::default(), );" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1578; end_line = 1578;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = ToolRouter::from_registry(&turn, &model, registry\
      , vec![], &Default::default());" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1581; end_line = 1581;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plan = ToolPlanProbe::from_router(router);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2055; end_line = 2059;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let selected = ToolPlanProbe::from_router(plan_with_model( &tu\
      rn, turn.model_info(), ToolPlanInputs::default(), ));" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2064; end_line = 2068;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let candidate = ToolPlanProbe::from_router(plan_with_model( &t\
      urn, &candidate_model, ToolPlanInputs::default(), ));" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2669; end_line = 2680;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_router = ToolRouter::from_registry( first_step_conte\
      xt.turn.as_ref(), first_step_context.turn.model_info(), first_\
      registry, super::hosted_model_tool_specs( first_step_context.t\
      urn.as_ref(), first_step_context.turn.model_info(), false, &[]\
      , ), &cache, );" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2681; end_line = 2681;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_plan = ToolPlanProbe::from_router(first_router);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2704; end_line = 2715;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_router = ToolRouter::from_registry( second_step_con\
      text.turn.as_ref(), second_step_context.turn.model_info(), sec\
      ond_registry, super::hosted_model_tool_specs( second_step_cont\
      ext.turn.as_ref(), second_step_context.turn.model_info(), fals\
      e, &[], ), &cache, );" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2716; end_line = 2716;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_plan = ToolPlanProbe::from_router(second_router);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2770; end_line = 2781;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = ToolRouter::from_registry( step_context.turn.as_r\
      ef(), step_context.turn.model_info(), registry, super::hosted_\
      model_tool_specs( step_context.turn.as_ref(), step_context.tur\
      n.model_info(), false, &[], ), &cache, );" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2782; end_line = 2782;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plan = ToolPlanProbe::from_router(router);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3766; end_line = 3766;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let plan = ToolPlanProbe::from_router(plan_with_model(&turn, t\
      urn.model_info(), inputs));" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3838; end_line = 3839;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let layer = toml::from_str(&format!(\"[apps.{connector}]\\n{po\
      licy}\")) .expect(\"valid Search app policy\");" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 83; end_line = 83;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let budget = Duration::from_secs(10);" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 84; end_line = 84;
    pattern_kind = "ident"; ctor_kind = "duration-unit";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let spent = Duration::from_secs(4);" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 182; end_line = 182;
    pattern_kind = "ident"; ctor_kind = "utf8";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_output = String::from_utf8([b\"early\\n\".as_slic\
      e(), late_output].concat())?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 183; end_line = 183;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let collected = CapturedStream::from(&collected_output);" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1227; end_line = 1227;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut task_context = std::task::Context::from_waker(futures:\
      :task::noop_waker_ref());" };
  { source = "core/src/unified_exec/process.rs"; line = 389; end_line = 389;
    pattern_kind = "ident"; ctor_kind = "utf8-lossy";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let aggregated_text = String::from_utf8_lossy(&aggregated);" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 791; end_line = 791;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let collected = CapturedStream::from(&collected_output);" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1165; end_line = 1165;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let collected = CapturedStream::from(&collected_output);" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 26; end_line = 37;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = HashMap::from([ (\"NO_COLOR\".to_string(), \"1\
      \".to_string()), (\"TERM\".to_string(), \"dumb\".to_string()),\
       (\"LANG\".to_string(), \"C.UTF-8\".to_string()), (\"LC_CTYPE\
      \".to_string(), \"C.UTF-8\".to_string()), (\"LC_ALL\".to_strin\
      g(), \"C.UTF-8\".to_string()), (\"COLORTERM\".to_string(), Str\
      ing::new()), (\"PAGER\".to_string(), \"cat\".to_string()), (\"\
      GIT_PAGER\".to_string(), \"cat\".to_string()), (\"GH_PAGER\".t\
      o_string(), \"cat\".to_string()), (\"CODEX_CI\".to_string(), \
      \"1\".to_string()), ]);" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 85; end_line = 101;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "block-head"; terminator = "semicolon";
    text = "let local_policy_env = HashMap::from([ (\"HOME\".to_string(), \
      \"/client-home\".to_string()), (\"PATH\".to_string(), \"/clien\
      t-path\".to_string()), (\"SHELL_SET\".to_string(), \"policy\".\
      to_string()), ( CODEX_VERSION_ENV_VAR.to_string(), \"client-ve\
      rsion\".to_string(), ), ( CODEX_PERMISSION_PROFILE_ENV_VAR.to_\
      string(), \"current-profile\".to_string(), ), ( codex_apply_pa\
      tch::CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS_ENV_VAR.to_string\
      (), \"1\".to_string(), ), ]);" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 102; end_line = 124;
    pattern_kind = "ident"; ctor_kind = "plain-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request_env = HashMap::from([ (\"HOME\".to_string(), \"/cl\
      ient-home\".to_string()), (\"PATH\".to_string(), \"/sandbox-pa\
      th\".to_string()), (\"OpenAI_Federation_Rule_Id\".to_string(),\
       \"rule\".to_string()), (\"SHELL_SET\".to_string(), \"policy\"\
      .to_string()), (\"CODEX_THREAD_ID\".to_string(), \"thread-1\".\
      to_string()), ( CODEX_VERSION_ENV_VAR.to_string(), \"client-ve\
      rsion\".to_string(), ), ( CODEX_PERMISSION_PROFILE_ENV_VAR.to_\
      string(), \"current-profile\".to_string(), ), ( codex_apply_pa\
      tch::CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS_ENV_VAR.to_string\
      (), \"1\".to_string(), ), ( \"CODEX_SANDBOX_NETWORK_DISABLED\"\
      .to_string(), \"1\".to_string(), ), ]);" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 233; end_line = 242;
    pattern_kind = "mut-ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut request = ExecRequest::from_sandbox_exec_request( laun\
      ch, ExecOptions { expiration: crate::exec::ExecExpiration::Def\
      aultTimeout, capture_policy: crate::exec::ExecCapturePolicy::S\
      hellTool, }, &[], ) .await .expect(\"exec request\");" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 519; end_line = 519;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let environments = TurnEnvironmentSnapshot::from_ready([remote\
      ]);" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 145; end_line = 151;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = UnifiedExecProcess::from_exec_server_started( st\
      arted, OutputDrainPolicy::WaitForOutputClosure, ) .check_for_e\
      arly_sandbox_denial() .await .expect(\"remote process should s\
      tart\");" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 162; end_line = 165;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = UnifiedExecProcess::from_exec_server_started( st\
      arted, OutputDrainPolicy::WaitForOutputClosure, );" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 264; end_line = 290;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = UnifiedExecProcess::from_exec_server_started( St\
      artedExecProcess { process: Arc::new(MockExecProcess { process\
      _id: \"test-process\".to_string().into(), write_response: Writ\
      eResponse { status: write_status, }, read_responses: Mutex::ne\
      w(VecDeque::from([ReadResponse { chunks: Vec::new(), next_seq:\
       1, exited: true, exit_code: Some(exit_code), closed: true, fa\
      ilure: None, sandbox_denied: true, }])), terminate_error: None\
      , wake_tx, cleanup: mpsc::unbounded_channel().0, }), sandbox_t\
      ype: Some(codex_sandboxing::SandboxType::None), }, OutputDrain\
      Policy::WaitForOutputClosure, ) .check_for_early_sandbox_denia\
      l() .await .expect(\"remote process should start\");" };
  { source = "core/src/unified_exec/stdin_approval_tests.rs"; line = 82; end_line = 83;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let baseline = PermissionProfile::from_runtime_permissions(&fi\
      le_system, NetworkSandboxPolicy::Restricted);" };
  { source = "core/src/unified_exec/stdin_approval_tests.rs"; line = 94; end_line = 95;
    pattern_kind = "ident"; ctor_kind = "named-from";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let baseline = PermissionProfile::from_runtime_permissions(&fi\
      le_system, NetworkSandboxPolicy::Enabled);" };
  { source = "core/src/unified_exec/stdin_approval_tests.rs"; line = 178; end_line = 183;
    pattern_kind = "ident"; ctor_kind = "json-deserialize";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let grants = serde_json::from_value(json!({ \"file_system\": {\
       \"read\": [turn.config.cwd.join(\"private-snapshot\")], \"wri\
      te\": [turn.config.cwd.join(\"private-metrics\")] } }))?;" };
]
