(* Completeness deepening round 43 (2026-12-25, tools
   line): body-level remaining type-ascribed let
   bindings [let <pattern>: <type> =
   <initializer>;] (457 occurrences over 17 of
   the 18 owning crates; see
   codex_body_let_typed_semantics for the census
   definition, the 64,250 primary-lens total and
   the shared semantic core).  This module bodies
   the core/tools + core/unified_exec share: 119 occurrences
   (test-file 71; core/tools 112, core/unified_exec 7) semantic 1:1,
   each occurrence a record of source, line,
   end_line, pattern_kind ([ident]/[ident-mut]/
   [tuple]/[slice]), type_kind (ascription-head
   category), context (what immediately precedes
   the binding), terminator ([semicolon]/
   [try-semicolon]) and binding text verbatim
   with whitespace outside string literals
   collapsed (comments dropped where collapsing
   would let them swallow code), in source
   order.  ococ overlap: OCaml spells this
   [let (x : t) = ..] with the annotation inside
   the pattern parentheses; registered only, no
   replacement. *)

open Codex_body_let_typed_semantics

let bodied_occurrences = 119

let all_occurrences : let_typed list = [

  { source = "core/src/tools/code_mode/wait_handler.rs"; line = 119; end_line = 121;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let args: ExecWaitArgs = parse_arguments(&arguments).inspe\
      ct_err(|_error| { telemetry.finish( false); })?;" };

  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 261; end_line = 261;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut history: Vec<_> = (0..=capacity).map(|i| attach(&i\
      .to_string())).collect();" };

  { source = "core/src/tools/handlers/config.rs"; line = 381; end_line = 382;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let change: ProposedSettings = serde_json::from_value(resp\
      onse) .map_err(|_| RespondToModel(\"Invalid settings confi\
      rmation.\".into()))?;" };

  { source = "core/src/tools/handlers/dynamic.rs"; line = 148; end_line = 148;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: Value = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 119; end_line = 119;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output: Box<dyn ToolOutput> = Box::new(output);" };

  { source = "core/src/tools/handlers/extension_tools.rs"; line = 73; end_line = 76;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let accessors: Vec<_> = selected .into_iter() .map(|env| (\
      env, step.fs_accessor(env))) .collect();" };

  { source = "core/src/tools/handlers/extension_tools.rs"; line = 560; end_line = 566;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let metadata: serde_json::Value = serde_json::from_str( ca\
      ptured_call .codex_turn_metadata .as_deref() .expect(\"tur\
      n metadata\"), ) .expect(\"metadata JSON\");" };

  { source = "core/src/tools/handlers/list_agent_models.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _: ListAgentModelsArgs = parse_arguments(&function_arg\
      uments(invocation.payload)?)?;" };

  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 261; end_line = 261;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let mut entries: Vec<_> = resources_by_server.into_iter().\
      collect();" };

  { source = "core/src/tools/handlers/mcp_resource.rs"; line = 537; end_line = 539;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "try-semicolon";
    text = "let value: Value = serde_json::from_str(raw_args).map_err(\
      |err| { FunctionCallError::RespondToModel(format!(\"failed\
       to parse function arguments: {err}\")) })?;" };

  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 67; end_line = 72;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let uris: Vec<String> = value[\"resources\"] .as_array() .\
      expect(\"resources array\") .iter() .map(|entry| entry[\"u\
      ri\"].as_str().unwrap().to_string()) .collect();" };

  { source = "core/src/tools/handlers/mcp_resource_tests.rs"; line = 111; end_line = 115;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let args: ListResourceArgs = serde_json::from_value(json!(\
      { \"server\": \"  hosted  \", \"cursor\": \"  next-page  \
      \" })) .expect(\"parse resource-list arguments\");" };

  { source = "core/src/tools/handlers/mod.rs"; line = 147; end_line = 147;
    pattern_kind = "ident-mut"; type_kind = "json-value";
    context = "block-head"; terminator = "try-semicolon";
    text = "let mut arguments: Value = parse_arguments(arguments)?;" };

  { source = "core/src/tools/handlers/multi_agents/close_agent.rs"; line = 45; end_line = 45;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: CloseAgentArgs = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/multi_agents/resume_agent.rs"; line = 45; end_line = 45;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: ResumeAgentArgs = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/multi_agents/send_input.rs"; line = 49; end_line = 49;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: SendInputArgs = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/multi_agents/spawn.rs"; line = 69; end_line = 69;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: SpawnAgentArgs = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 64; end_line = 64;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: WaitArgs = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/multi_agents_spec.rs"; line = 870; end_line = 875;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let visible_models: Vec<&ModelPreset> = models .iter() .fi\
      lter(|model| model.show_in_picker) .filter(|model| model_s\
      upports_multi_agent_backend(model, multi_agent_version)) .\
      take(MAX_SPAWN_AGENT_MODEL_OVERRIDES) .collect();" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 458; end_line = 459;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: SpawnAgentResult = serde_json::from_str(&conte\
      nt).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 645; end_line = 646;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: SpawnAgentResult = serde_json::from_str(&conte\
      nt).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 702; end_line = 703;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: SpawnAgentResult = serde_json::from_str(&conte\
      nt).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 765; end_line = 766;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: SpawnAgentResult = serde_json::from_str(&conte\
      nt).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 842; end_line = 843;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: SpawnAgentResult = serde_json::from_str(&conte\
      nt).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 899; end_line = 900;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: SpawnAgentResult = serde_json::from_str(&conte\
      nt).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 962; end_line = 963;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: SpawnAgentResult = serde_json::from_str(&conte\
      nt).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1023; end_line = 1024;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: serde_json::Value = serde_json::from_str(&cont\
      ent).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1062; end_line = 1063;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: serde_json::Value = serde_json::from_str(&cont\
      ent).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1201; end_line = 1202;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let spawn_result: SpawnAgentResult = serde_json::from_str(\
      &content).expect(\"spawn result should parse\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1589; end_line = 1590;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: ListAgentsResult = serde_json::from_str(&conte\
      nt).expect(\"list_agents result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1680; end_line = 1681;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: ListAgentsResult = serde_json::from_str(&conte\
      nt).expect(\"list_agents result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1741; end_line = 1742;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: ListAgentsResult = serde_json::from_str(&conte\
      nt).expect(\"list_agents result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1812; end_line = 1813;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: ListAgentsResult = serde_json::from_str(&conte\
      nt).expect(\"list_agents result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1933; end_line = 1936;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ops_for_agent: Vec<&Op> = ops .iter() .filter_map(|(id\
      , op)| (*id == agent_id).then_some(op)) .collect();" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2273; end_line = 2274;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: serde_json::Value = serde_json::from_str(&cont\
      ent).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2419; end_line = 2420;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: SpawnAgentResult = serde_json::from_str(&conte\
      nt).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2524; end_line = 2525;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: SpawnAgentResult = serde_json::from_str(&conte\
      nt).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2583; end_line = 2584;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: SpawnAgentResult = serde_json::from_str(&conte\
      nt).expect(\"spawn_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2698; end_line = 2701;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ops_for_agent: Vec<&Op> = ops .iter() .filter_map(|(id\
      , op)| (*id == agent_id).then_some(op)) .collect();" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2833; end_line = 2834;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: resume_agent::ResumeAgentResult = serde_json::\
      from_str(&content).expect(\"resume_agent result should be \
      json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2901; end_line = 2902;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: resume_agent::ResumeAgentResult = serde_json::\
      from_str(&content).expect(\"resume_agent result should be \
      json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2917; end_line = 2918;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: serde_json::Value = serde_json::from_str(&cont\
      ent).expect(\"send_input result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3100; end_line = 3101;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: crate::tools::handlers::multi_agents_v2::wait:\
      :WaitAgentResult = serde_json::from_str(&content).expect(\
      \"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3145; end_line = 3146;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: crate::tools::handlers::multi_agents_v2::wait:\
      :WaitAgentResult = serde_json::from_str(&content).expect(\
      \"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3182; end_line = 3183;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: crate::tools::handlers::multi_agents_v2::wait:\
      :WaitAgentResult = serde_json::from_str(&content).expect(\
      \"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3237; end_line = 3238;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: crate::tools::handlers::multi_agents_v2::wait:\
      :WaitAgentResult = serde_json::from_str(&content).expect(\
      \"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3277; end_line = 3278;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: crate::tools::handlers::multi_agents_v2::wait:\
      :WaitAgentResult = serde_json::from_str(&content).expect(\
      \"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3342; end_line = 3343;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: crate::tools::handlers::multi_agents_v2::wait:\
      :WaitAgentResult = serde_json::from_str(&content).expect(\
      \"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3377; end_line = 3378;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: wait::WaitAgentResult = serde_json::from_str(&\
      content).expect(\"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3432; end_line = 3433;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: wait::WaitAgentResult = serde_json::from_str(&\
      content).expect(\"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3524; end_line = 3525;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: wait::WaitAgentResult = serde_json::from_str(&\
      content).expect(\"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3615; end_line = 3616;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: crate::tools::handlers::multi_agents_v2::wait:\
      :WaitAgentResult = serde_json::from_str(&content).expect(\
      \"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3697; end_line = 3698;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: crate::tools::handlers::multi_agents_v2::wait:\
      :WaitAgentResult = serde_json::from_str(&content).expect(\
      \"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3789; end_line = 3790;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: crate::tools::handlers::multi_agents_v2::wait:\
      :WaitAgentResult = serde_json::from_str(&content).expect(\
      \"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3878; end_line = 3879;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: crate::tools::handlers::multi_agents_v2::wait:\
      :WaitAgentResult = serde_json::from_str(&content).expect(\
      \"wait_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3970; end_line = 3971;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: InterruptAgentResult = serde_json::from_str(&c\
      ontent).expect(\"interrupt_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4162; end_line = 4163;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: InterruptAgentResult = serde_json::from_str(&c\
      ontent).expect(\"interrupt_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4194; end_line = 4195;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: ListAgentsResult = serde_json::from_str(&conte\
      nt).expect(\"list_agents result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4404; end_line = 4405;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result: close_agent::CloseAgentResult = serde_json::fr\
      om_str(&content).expect(\"close_agent result should be jso\
      n\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4497; end_line = 4498;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_result: serde_json::Value = serde_json::from_str\
      (&child_content).expect(\"child spawn result should be jso\
      n\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4522; end_line = 4523;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let grandchild_result: serde_json::Value = serde_json::fro\
      m_str(&grandchild_content).expect(\"grandchild spawn resul\
      t should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4542; end_line = 4543;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let close_result: close_agent::CloseAgentResult = serde_js\
      on::from_str(&close_content).expect(\"close_agent result s\
      hould be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4568; end_line = 4569;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child_resume_result: resume_agent::ResumeAgentResult =\
       serde_json::from_str(&child_resume_content).expect(\"resu\
      me result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4604; end_line = 4606;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let close_again_result: close_agent::CloseAgentResult = se\
      rde_json::from_str(&close_again_content) .expect(\"second \
      close_agent result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4641; end_line = 4642;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parent_resume_result: resume_agent::ResumeAgentResult \
      = serde_json::from_str(&parent_resume_content).expect(\"pa\
      rent resume result should be json\");" };

  { source = "core/src/tools/handlers/multi_agents_v2/followup_task.rs"; line = 37; end_line = 37;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: FollowupTaskArgs = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/multi_agents_v2/interrupt_agent.rs"; line = 65; end_line = 65;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: InterruptAgentArgs = parse_arguments(&arguments)\
      ?;" };

  { source = "core/src/tools/handlers/multi_agents_v2/list_agents.rs"; line = 44; end_line = 44;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: ListAgentsArgs = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/multi_agents_v2/send_message.rs"; line = 37; end_line = 37;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: SendMessageArgs = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/multi_agents_v2/spawn.rs"; line = 111; end_line = 111;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: SpawnAgentArgs = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; line = 51; end_line = 51;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: WaitArgs = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/request_permissions.rs"; line = 51; end_line = 51;
    pattern_kind = "ident-mut"; type_kind = "json-value";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let mut arguments: Value = parse_arguments(arguments)?;" };

  { source = "core/src/tools/handlers/request_permissions.rs"; line = 53; end_line = 58;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let mut args: RequestPermissionsArgs = serde_json::from_va\
      lue(arguments).map_err(|err| { FunctionCallError::RespondT\
      oModel(format!( \"failed to parse function arguments: {err\
      }\" )) })?;" };

  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 121; end_line = 121;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let args: RequestPluginInstallArgs = parse_arguments(&argu\
      ments)?;" };

  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 131; end_line = 131;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let args: RecommendedPluginInstallArgs = parse_arguments(&\
      arguments)?;" };

  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 131; end_line = 135;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let current: RecommendedPluginInstallArgs = serde_json::fr\
      om_value(json!({ \"plugin_id\": \"google-drive@openai-cura\
      ted-remote\", \"suggest_reason\": \"Use Google Drive for t\
      his request\" })) .expect(\"current arguments should deser\
      ialize\");" };

  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 136; end_line = 142;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let legacy: RecommendedPluginInstallArgs = serde_json::fro\
      m_value(json!({ \"tool_type\": \"plugin\", \"action_type\"\
      : \"install\", \"tool_id\": \"google-drive@openai-curated-\
      remote\", \"suggest_reason\": \"Use Google Drive for this \
      request\" })) .expect(\"legacy arguments should deserializ\
      e\");" };

  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 194; end_line = 194;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed: ConfigToml = toml::from_str(&contents).expect(\
      \"parse config\");" };

  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 223; end_line = 223;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed: ConfigToml = toml::from_str(&contents).expect(\
      \"parse config\");" };

  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 270; end_line = 270;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parsed: ConfigToml = toml::from_str(&contents).expect(\
      \"parse config\");" };

  { source = "core/src/tools/handlers/request_user_input.rs"; line = 74; end_line = 74;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let args: RequestUserInputToolArgs = parse_arguments(&argu\
      ments)?;" };

  { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 105; end_line = 105;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: RequestUserInputAsyncArgs = parse_arguments(&arg\
      uments)?;" };

  { source = "core/src/tools/handlers/request_user_input_spec.rs"; line = 167; end_line = 170;
    pattern_kind = "ident"; type_kind = "collection";
    context = "block-head"; terminator = "semicolon";
    text = "let mode_names: Vec<&str> = available_modes .iter() .map(|\
      mode| mode.display_name()) .collect();" };

  { source = "core/src/tools/handlers/send_message_to_user_async.rs"; line = 44; end_line = 44;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: SendMessageToUserAsyncArgs = parse_arguments(arg\
      uments)?;" };

  { source = "core/src/tools/handlers/sleep.rs"; line = 94; end_line = 94;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: SleepArgs = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/test_sync.rs"; line = 102; end_line = 102;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: TestSyncArgs = parse_arguments(&arguments)?;" };

  { source = "core/src/tools/handlers/tool_search.rs"; line = 456; end_line = 457;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let runtime: Arc<dyn CoreToolRuntime> = Arc::new(McpHandle\
      r::new(info.clone()).expect(\"MCP tool should convert\"));" };

  { source = "core/src/tools/handlers/tool_search.rs"; line = 573; end_line = 576;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mcp_runtime: Arc<dyn CoreToolRuntime> = Arc::new( McpH\
      andler::new(tool_info(\"calendar\", \"create_event\", \"Cr\
      eate events\")) .expect(\"MCP tool should convert\"), );" };

  { source = "core/src/tools/handlers/unified_exec.rs"; line = 45; end_line = 45;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: TerminalSessionArgs = parse_arguments(arguments)\
      ?;" };

  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 207; end_line = 207;
    pattern_kind = "ident"; type_kind = "reference";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let manager: &UnifiedExecProcessManager = &session.service\
      s.unified_exec_manager;" };

  { source = "core/src/tools/handlers/unified_exec/exec_command.rs"; line = 435; end_line = 435;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: ExecCommandWorkdirArgs = parse_arguments(argumen\
      ts)?;" };

  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 171; end_line = 171;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let workdir: ExecCommandWorkdirArgs = parse_arguments(argu\
      ments)?;" };

  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 52; end_line = 52;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: ExecCommandArgs = parse_arguments(json)?;" };

  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 73; end_line = 73;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: ExecCommandArgs = parse_arguments(json)?;" };

  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 117; end_line = 119;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: ExecCommandArgs = parse_arguments( r#\"{\"cmd\":\
      \"sh -c 'test \\\"$CODEX_TEST_LOGIN_PATH_RESET\\\" = 1 && \
      printf \\\"%s\\\\n\\\" \\\"$PATH\\\" && command -v rg'\"}\
      \"#, )?;" };

  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 178; end_line = 180;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: ExecCommandArgs = parse_arguments( r#\"{\"cmd\":\
      \"shopt -q login_shell || exit 90; case $- in *e*) ;; *) e\
      xit 91 ;; esac; /bin/sh -c 'printf \\\"%s\\\\n\\\" \\\"$PA\
      TH\\\"'; exit 23\",\"login\":true}\"#, )?;" };

  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 233; end_line = 233;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let args: ExecCommandArgs = parse_arguments(arguments)?;" };

  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 256; end_line = 256;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "try-semicolon";
    text = "let mut args: ExecCommandArgs = parse_arguments(r#\"{\"cmd\
      \":\"pwd\",\"login\":false}\"#)?;" };

  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 294; end_line = 294;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: ExecCommandArgs = parse_arguments(&json)?;" };

  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 324; end_line = 324;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: ExecCommandArgs = parse_arguments(json)?;" };

  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 344; end_line = 344;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: ExecCommandArgs = parse_arguments(json)?;" };

  { source = "core/src/tools/handlers/view_image.rs"; line = 207; end_line = 208;
    pattern_kind = "ident"; type_kind = "smart-pointer";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let image_url: Arc<str> = Arc::from(data_url_from_bytes(\"\
      application/octet-stream\", &file_bytes));" };

  { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 133; end_line = 133;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let args: WaitForEnvironmentArgs = parse_arguments(&argume\
      nts)?;" };

  { source = "core/src/tools/parallel.rs"; line = 742; end_line = 743;
    pattern_kind = "ident"; type_kind = "reference";
    context = "block-head"; terminator = "semicolon";
    text = "let buffer: &'static std::sync::Mutex<Vec<u8>> = Box::leak\
      (Box::new(std::sync::Mutex::new(Vec::new())));" };

  { source = "core/src/tools/parallel.rs"; line = 850; end_line = 851;
    pattern_kind = "ident"; type_kind = "reference";
    context = "block-head"; terminator = "semicolon";
    text = "let buffer: &'static std::sync::Mutex<Vec<u8>> = Box::leak\
      (Box::new(std::sync::Mutex::new(Vec::new())));" };

  { source = "core/src/tools/parallel.rs"; line = 1118; end_line = 1119;
    pattern_kind = "ident"; type_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handlers: [Arc<dyn CoreToolRuntime>; 2] = [parallel_ha\
      ndler.clone(), queued_handler.clone()];" };

  { source = "core/src/tools/router_tests.rs"; line = 81; end_line = 91;
    pattern_kind = "ident"; type_kind = "named-struct-enum";
    context = "block-head"; terminator = "semicolon";
    text = "let item: ResponseItem = serde_json::from_value(json!({ \"\
      type\": \"function_call\", \"id\": \"fc_review\", \"call_i\
      d\": \"call-review\", \"namespace\": namespace, \"name\": \
      name, \"arguments\": r#\"{\"message\":\"opaque-message\"}\
      \"#, \"encrypted_content\": \"opaque-replay\", \"encrypted\
      _function_args\": [\"message\"], })) .unwrap();" };

  { source = "core/src/tools/router_tests.rs"; line = 168; end_line = 169;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "block-head"; terminator = "semicolon";
    text = "let arguments: serde_json::Value = serde_json::from_str(ca\
      ll.function_arguments()?).expect(\"test arguments should p\
      arse\");" };

  { source = "core/src/tools/router_tests.rs"; line = 752; end_line = 753;
    pattern_kind = "ident"; type_kind = "json-value";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let value: serde_json::Value = serde_json::from_str(&text)\
      .expect(\"extension tool output should be json\");" };

  { source = "core/src/tools/spec_plan.rs"; line = 1605; end_line = 1632;
    pattern_kind = "ident"; type_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handlers: [Arc<dyn CoreToolRuntime>; 3] = [ Arc::new(L\
      istMcpResourcesHandler::new( namespace, messages.and_then(\
      |messages| messages.list_mcp_resources.as_ref()), include_\
      environment_id, )), Arc::new(ListMcpResourceTemplatesHandl\
      er::new( namespace, messages.and_then(|messages| messages.\
      list_mcp_resource_templates.as_ref()), include_environment\
      _id, )), Arc::new(ReadMcpResourceHandler::new( namespace, \
      messages.and_then(|messages| messages.read_mcp_resource.as\
      _ref()), include_environment_id, context .turn_context .co\
      nfig .features .enabled(Feature::AppsResourceLinks) && con\
      text .mcp .config() .mcp_server_catalog .server_by_name(CO\
      DEX_APPS_MCP_SERVER_NAME) .is_some(), )), ];" };

  { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 10; end_line = 11;
    pattern_kind = "ident"; type_kind = "reference";
    context = "block-head"; terminator = "semicolon";
    text = "let buffer: &'static std::sync::Mutex<Vec<u8>> = Box::leak\
      (Box::new(std::sync::Mutex::new(Vec::new())));" };

  { source = "core/src/tools/spec_plan_tests.rs"; line = 422; end_line = 424;
    pattern_kind = "ident"; type_kind = "dyn-trait-object";
    context = "block-head"; terminator = "semicolon";
    text = "let handler: Arc<dyn CoreToolRuntime> = Arc::new( McpHandl\
      er::new(mcp_tool(server, namespace, name)).expect(\"MCP to\
      ol spec should build\"), );" };

  { source = "core/src/unified_exec/async_watcher.rs"; line = 72; end_line = 75;
    pattern_kind = "ident-mut"; type_kind = "named-struct-enum";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut output: Buffer = Buffer { pending: Vec::new(), emi\
      tter, };" };

  { source = "core/src/unified_exec/async_watcher.rs"; line = 77; end_line = 77;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut grace_sleep: Option<Pin<Box<Sleep>>> = None;" };

  { source = "core/src/unified_exec/process.rs"; line = 519; end_line = 519;
    pattern_kind = "ident-mut"; type_kind = "scalar-string-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut last_seq: u64 = 0;" };

  { source = "core/src/unified_exec/process_manager.rs"; line = 1699; end_line = 1699;
    pattern_kind = "ident-mut"; type_kind = "option-result";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut post_exit_deadline: Option<Instant> = None;" };

  { source = "core/src/unified_exec/process_manager.rs"; line = 1835; end_line = 1839;
    pattern_kind = "ident-mut"; type_kind = "collection";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut meta: Vec<(i32, Instant, bool)> = store .processes\
       .iter() .map(|(id, entry)| (*id, entry.last_used, entry.p\
      rocess.has_exited())) .collect();" };

  { source = "core/src/unified_exec/process_manager.rs"; line = 1882; end_line = 1886;
    pattern_kind = "ident"; type_kind = "collection";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let protected: HashSet<i32> = by_recency .iter() .take(8) \
      .map(|(process_id, _, _)| *process_id) .collect();" };

  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 409; end_line = 409;
    pattern_kind = "ident"; type_kind = "array";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let chunks: [&[u8]; 3] = [b\"01234567\", b\"89ABCDEF\", b\
      \"ghijklmnopq\"];" };
]
