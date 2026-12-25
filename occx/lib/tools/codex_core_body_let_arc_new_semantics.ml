(* Completeness deepening round 46 (2026-12-25, tools
   line): body-level remaining Arc::new let bindings
   [let <name> = Arc::new(<inner>);] (547
   occurrences over 13 of the 18 owning crates; see
   codex_body_let_arc_new_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   core (core/tools + core/unified_exec) share: 177 occurrences (test-file 134; core/tools 162, core/unified_exec 15)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] /
   [mut-ident]), inner_kind (the shape of the value
   moved into the Arc), context (what immediately
   precedes the binding), terminator ([semicolon])
   and binding text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  ococ overlap: OCaml values are already
   heap-shared and the GC replaces the strong count;
   there is no Arc/Weak distinction to transcribe,
   registered only, no replacement. *)

open Codex_body_let_arc_new_semantics

let bodied_occurrences = 177

let all_occurrences : let_arc_new list = [

  { source = "core/src/tools/code_mode/delegate.rs"; line = 95; end_line = 100;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let cell = Arc::new(YieldedCell { session: Arc::downgrade(session)\
      , call_id: call_id.into(), cell_id: self.cell_id.clone(), collecte\
      d: AtomicBool::new(false), });" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 215; end_line = 218;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let host = Arc::new(CoreTurnHost { session, tool_runtime, });" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 125; end_line = 125;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 127; end_line = 133;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = Arc::new(ToolRouter::from_registry( &turn, turn.model\
      _info(), registry, Vec::new(), &Default::default(), ));" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 135; end_line = 138;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let broker = Arc::new(CodeModeDispatchBroker::new( session.thread_\
      id, Default::default(), ));" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 207; end_line = 207;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 208; end_line = 208;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 209; end_line = 212;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let broker = Arc::new(CodeModeDispatchBroker::new( session.thread_\
      id, Default::default(), ));" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 279; end_line = 279;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let events = Arc::new(Events::default());" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 283; end_line = 283;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 100; end_line = 100;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let dispatch_broker = Arc::new(CodeModeDispatchBroker::new(thread_\
      id, executed_tool_calls));" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 160; end_line = 163;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = Arc::new(CodeModeCellDelegate { broker: Arc::clone(\
      &self.dispatch_broker), step_context, });" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 530; end_line = 530;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 532; end_line = 540;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = Arc::new(ToolRouter::from_parts( ToolRegistry::empty_\
      for_test(), Vec::new(), ToolMode::CodeModeOnly, BTreeMap::new(), N\
      one, None, &[], ));" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 542; end_line = 542;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tracker = Arc::new(tokio::sync::Mutex::new(TurnDiffTracker::ne\
      w()));" };
  { source = "core/src/tools/events.rs"; line = 663; end_line = 663;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tracker = Arc::new(Mutex::new(TurnDiffTracker::new()));" };
  { source = "core/src/tools/events.rs"; line = 753; end_line = 753;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tracker = Arc::new(Mutex::new(TurnDiffTracker::new()));" };
  { source = "core/src/tools/events.rs"; line = 810; end_line = 810;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tracker = Arc::new(Mutex::new(TurnDiffTracker::new()));" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 522; end_line = 528;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let capture = Arc::new(ResultBodyTurn { owner, auth_mode, turn_id:\
       turn.sub_id.clone(), origin: Arc::downgrade(&turn.turn_metadata_s\
      tate), retained: Mutex::default(), });" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 46; end_line = 46;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 426; end_line = 426;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 465; end_line = 465;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let captured_call = Arc::new(Mutex::new(None));" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 466; end_line = 466;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let captured_sandbox_cwds = Arc::new(Mutex::new(Vec::new()));" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 78; end_line = 82;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let spec = Arc::new(create_tool_spec( &tool_info, agent_plugin, sc\
      hema_max_bytes, )?);" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 854; end_line = 854;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 888; end_line = 888;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 918; end_line = 918;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 985; end_line = 985;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 946; end_line = 946;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 947; end_line = 947;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1186; end_line = 1186;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1187; end_line = 1187;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1527; end_line = 1527;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1528; end_line = 1528;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1701; end_line = 1701;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1702; end_line = 1702;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1762; end_line = 1762;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1763; end_line = 1763;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1833; end_line = 1833;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1834; end_line = 1834;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1889; end_line = 1889;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1890; end_line = 1890;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1966; end_line = 1966;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1967; end_line = 1967;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2123; end_line = 2123;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2124; end_line = 2124;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2176; end_line = 2176;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2177; end_line = 2177;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2887; end_line = 2887;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2888; end_line = 2888;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3038; end_line = 3038;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3039; end_line = 3039;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3206; end_line = 3206;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3207; end_line = 3207;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3261; end_line = 3261;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3262; end_line = 3262;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3553; end_line = 3553;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3554; end_line = 3554;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3643; end_line = 3643;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3644; end_line = 3644;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3725; end_line = 3725;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3726; end_line = 3726;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3817; end_line = 3817;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3818; end_line = 3818;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4121; end_line = 4121;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4122; end_line = 4122;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4217; end_line = 4217;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4218; end_line = 4218;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 37; end_line = 37;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 28; end_line = 28;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/test_sync.rs"; line = 171; end_line = 171;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let barrier = Arc::new(Barrier::new(args.participants));" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 118; end_line = 118;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handler = Arc::new(ToolSearchHandler::new(search_infos, source\
      _listing));" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 407; end_line = 407;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let index = Arc::new(ToolSearchIndex::new(&search_infos));" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 480; end_line = 481;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let replacement = Arc::new(McpHandler::new(info).expect(\"replacem\
      ent MCP tool should convert\"));" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 33; end_line = 33;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 120; end_line = 120;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shell = Arc::new(get_shell(ShellType::Bash).expect(\"bash shou\
      ld be available\"));" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 181; end_line = 181;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shell = Arc::new(get_shell(ShellType::Bash).expect(\"bash shou\
      ld be available\"));" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 235; end_line = 238;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shell = Arc::new(Shell { shell_type, shell_path: PathBuf::from\
      (shell_path), });" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 265; end_line = 268;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let shell = Arc::new(Shell { shell_type, shell_path: PathBuf::from\
      (selected), });" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 366; end_line = 366;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 487; end_line = 487;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 521; end_line = 521;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 590; end_line = 590;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 405; end_line = 405;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 436; end_line = 436;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 476; end_line = 476;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 511; end_line = 511;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/network_approval.rs"; line = 656; end_line = 656;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let created = Arc::new(PendingHostApproval::new());" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 184; end_line = 184;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wakes = Arc::new(WakeCount::default());" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 573; end_line = 573;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wakes = Arc::new(WakeCount::default());" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 648; end_line = 648;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let stale = Arc::new(PendingHostApproval::new());" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 897; end_line = 897;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let service = Arc::new(NetworkApprovalService::default());" };
  { source = "core/src/tools/parallel.rs"; line = 155; end_line = 155;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call_state = Arc::new(ToolCallState::default());" };
  { source = "core/src/tools/parallel.rs"; line = 880; end_line = 880;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/parallel.rs"; line = 881; end_line = 881;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn_context = Arc::new(turn_context);" };
  { source = "core/src/tools/parallel.rs"; line = 902; end_line = 910;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = Arc::new(ToolRouter::from_parts( ToolRegistry::from_t\
      ools([handler]), Vec::new(), ToolMode::Direct, BTreeMap::new(), No\
      ne, None, &[], ));" };
  { source = "core/src/tools/parallel.rs"; line = 912; end_line = 912;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tracker = Arc::new(tokio::sync::Mutex::new(TurnDiffTracker::ne\
      w()));" };
  { source = "core/src/tools/parallel.rs"; line = 1098; end_line = 1098;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let lifecycle = Arc::new(PausedToolLifecycle::default());" };
  { source = "core/src/tools/parallel.rs"; line = 1104; end_line = 1104;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/parallel.rs"; line = 1105; end_line = 1105;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn_context = Arc::new(turn_context);" };
  { source = "core/src/tools/parallel.rs"; line = 1108; end_line = 1112;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let parallel_handler = Arc::new(ImmediateHandler { tool_name: tool\
      _name.clone(), supports_parallel: true, calls: AtomicUsize::defaul\
      t(), });" };
  { source = "core/src/tools/parallel.rs"; line = 1113; end_line = 1117;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let queued_handler = Arc::new(ImmediateHandler { tool_name: queued\
      _name.clone(), supports_parallel: false, calls: AtomicUsize::defau\
      lt(), });" };
  { source = "core/src/tools/parallel.rs"; line = 1121; end_line = 1129;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = Arc::new(ToolRouter::from_parts( ToolRegistry::from_t\
      ools(handlers), Vec::new(), ToolMode::Direct, BTreeMap::new(), Non\
      e, None, &[], ));" };
  { source = "core/src/tools/parallel.rs"; line = 1131; end_line = 1131;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tracker = Arc::new(tokio::sync::Mutex::new(TurnDiffTracker::ne\
      w()));" };
  { source = "core/src/tools/parallel_observation_tests.rs"; line = 21; end_line = 21;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let observer = Arc::new(Observer::default());" };
  { source = "core/src/tools/parallel_trace_tests.rs"; line = 41; end_line = 49;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = Arc::new(ToolRouter::from_parts( ToolRegistry::from_t\
      ools([]), Vec::new(), ToolMode::Direct, BTreeMap::new(), None, Non\
      e, &[], ));" };
  { source = "core/src/tools/registry_tests.rs"; line = 244; end_line = 246;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plain_handler = Arc::new(TestHandler { tool_name: plain_name.c\
      lone(), }) as Arc<dyn CoreToolRuntime>;" };
  { source = "core/src/tools/registry_tests.rs"; line = 247; end_line = 249;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let namespaced_handler = Arc::new(TestHandler { tool_name: namespa\
      ced_name.clone(), }) as Arc<dyn CoreToolRuntime>;" };
  { source = "core/src/tools/registry_tests.rs"; line = 299; end_line = 301;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let winner = Arc::new(TestHandler { tool_name: first_name.clone(),\
       }) as Arc<dyn CoreToolRuntime>;" };
  { source = "core/src/tools/registry_tests.rs"; line = 402; end_line = 402;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = Arc::new(ToolCallState::default());" };
  { source = "core/src/tools/registry_tests.rs"; line = 414; end_line = 416;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let trusted = Arc::new(TestHandler { tool_name: tool_name.clone(),\
       }) as Arc<dyn CoreToolRuntime>;" };
  { source = "core/src/tools/registry_tests.rs"; line = 417; end_line = 419;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let external = Arc::new(TestHandler { tool_name: tool_name.clone()\
      , });" };
  { source = "core/src/tools/registry_tests.rs"; line = 445; end_line = 445;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/registry_tests.rs"; line = 455; end_line = 455;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plain_readiness_waits = Arc::new(AtomicUsize::new(0));" };
  { source = "core/src/tools/registry_tests.rs"; line = 456; end_line = 456;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let namespaced_readiness_waits = Arc::new(AtomicUsize::new(0));" };
  { source = "core/src/tools/registry_tests.rs"; line = 457; end_line = 462;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let plain_handler = Arc::new(ReadinessTestHandler { handler: TestH\
      andler { tool_name: plain_name.clone(), }, readiness_waits: Arc::c\
      lone(&plain_readiness_waits), }) as Arc<dyn CoreToolRuntime>;" };
  { source = "core/src/tools/registry_tests.rs"; line = 463; end_line = 468;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let namespaced_handler = Arc::new(ReadinessTestHandler { handler: \
      TestHandler { tool_name: namespaced_name.clone(), }, readiness_wai\
      ts: Arc::clone(&namespaced_readiness_waits), });" };
  { source = "core/src/tools/registry_tests.rs"; line = 780; end_line = 782;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let executor = Arc::new(EchoInputHook { calls: AtomicUsize::new(0)\
      , });" };
  { source = "core/src/tools/registry_tests.rs"; line = 794; end_line = 794;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/registry_tests.rs"; line = 882; end_line = 882;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/registry_tests.rs"; line = 883; end_line = 883;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/registry_tests.rs"; line = 1162; end_line = 1162;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let records = Arc::new(std::sync::Mutex::new(Vec::new()));" };
  { source = "core/src/tools/registry_tests.rs"; line = 1170; end_line = 1173;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ok_handler = Arc::new(LifecycleTestHandler { tool_name: ok_too\
      l.clone(), result: LifecycleTestResult::Ok { success: false }, }) \
      as Arc<dyn CoreToolRuntime>;" };
  { source = "core/src/tools/registry_tests.rs"; line = 1174; end_line = 1177;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let failing_handler = Arc::new(LifecycleTestHandler { tool_name: f\
      ailing_tool.clone(), result: LifecycleTestResult::Err, }) as Arc<d\
      yn CoreToolRuntime>;" };
  { source = "core/src/tools/registry_tests.rs"; line = 1181; end_line = 1186;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let partial_handler = Arc::new(LifecycleTestHandler { tool_name: p\
      artial_tool.clone(), result: LifecycleTestResult::ErrAfterSideEffe\
      ct { path: partial_path.clone(), }, }) as Arc<dyn CoreToolRuntime>\
      ;" };
  { source = "core/src/tools/registry_tests.rs"; line = 1188; end_line = 1191;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reviewed_handler = Arc::new(LifecycleTestHandler { tool_name: \
      reviewed_tool.clone(), result: LifecycleTestResult::Err, });" };
  { source = "core/src/tools/registry_tests.rs"; line = 1200; end_line = 1200;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/registry_tests.rs"; line = 1201; end_line = 1201;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/registry_tests.rs"; line = 1453; end_line = 1459;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recorder = Arc::new(CancelledPatchHook { started: tokio::sync:\
      :Notify::new(), stopped: tokio_util::sync::CancellationToken::new(\
      ), calls: std::sync::Mutex::new(Vec::new()), finishes: finish_tx, \
      cancel_on_allow: matches!(point, PatchCancellationPoint::OnAllow).\
      then(|| token.clone()), });" };
  { source = "core/src/tools/registry_tests.rs"; line = 1479; end_line = 1479;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/registry_tests.rs"; line = 1480; end_line = 1480;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/registry_tests.rs"; line = 1481; end_line = 1481;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handler = Arc::new(crate::tools::handlers::ExecCommandHandler:\
      :default());" };
  { source = "core/src/tools/registry_tests.rs"; line = 1482; end_line = 1490;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let router = Arc::new(crate::tools::router::ToolRouter::from_parts\
      ( ToolRegistry::with_handler_for_test(handler), Vec::new(), codex_\
      protocol::openai_models::ToolMode::Direct, BTreeMap::new(), None, \
      None, &[], ));" };
  { source = "core/src/tools/registry_tests.rs"; line = 1492; end_line = 1494;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tracker = Arc::new(tokio::sync::Mutex::new( crate::turn_diff_t\
      racker::TurnDiffTracker::new(), ));" };
  { source = "core/src/tools/registry_tests.rs"; line = 1500; end_line = 1500;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = Arc::new(ToolCallState::default());" };
  { source = "core/src/tools/router_tests.rs"; line = 219; end_line = 219;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/router_tests.rs"; line = 435; end_line = 435;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/router_tests.rs"; line = 541; end_line = 541;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/router_tests.rs"; line = 566; end_line = 566;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/router_tests.rs"; line = 653; end_line = 654;
    pattern_kind = "ident"; inner_kind = "call";
    context = "block-head"; terminator = "semicolon";
    text = "let runtime = Arc::new(McpHandler::new(tool_info).expect(\"MCP too\
      l spec should build\")) as Arc<dyn CoreToolRuntime>;" };
  { source = "core/src/tools/router_tests.rs"; line = 668; end_line = 668;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/spec_plan.rs"; line = 2207; end_line = 2207;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let runtime = Arc::new(ExtensionToolAdapter::new(executor));" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 592; end_line = 596;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let policy = Arc::new(codex_extension_api::ToolPolicy { dynamic_to\
      ols_only: true, allowed_tools: Some(vec![ToolName::plain(\"update_\
      plan\")]), ..Default::default() });" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 649; end_line = 649;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 703; end_line = 703;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 743; end_line = 743;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 835; end_line = 835;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1361; end_line = 1361;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1362; end_line = 1364;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mcp = Arc::new(codex_mcp::McpBinding::empty(mcp_config_for_tes\
      t( &turn.config, )));" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2378; end_line = 2378;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2657; end_line = 2657;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_turn = Arc::new(first_turn);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2692; end_line = 2692;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_turn = Arc::new(second_turn);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2753; end_line = 2753;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 4061; end_line = 4064;
    pattern_kind = "ident"; inner_kind = "struct-literal";
    context = "block-head"; terminator = "semicolon";
    text = "let image_generation_tool = Arc::new(TestNamespaceExtensionTool { \
      namespace: \"image_gen\", tool_name: \"imagegen\", });" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 143; end_line = 143;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 144; end_line = 144;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 230; end_line = 230;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 231; end_line = 231;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 267; end_line = 267;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 268; end_line = 268;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 313; end_line = 313;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 314; end_line = 314;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let turn = Arc::new(turn);" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 50; end_line = 50;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = Arc::new(UnifiedExecProcess::from_spawned(spawned, S\
      andboxType::None));" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 111; end_line = 129;
    pattern_kind = "ident"; inner_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = Arc::new( manager .open_session_with_prepared_exec_e\
      nv( process_id, &request, None, codex_sandboxing::WindowsSandboxPr\
      oxySettingsMode::Reconcile, codex_exec_server::ExecStartOptions::d\
      efault(), tty, turn.initial_environments .resolve_env( None) .expe\
      ct(\"turn environment\") .environment() .as_ref(), ) .await? .chec\
      k_for_early_sandbox_denial() .await?, );" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 683; end_line = 683;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let allow_terminate = Arc::new(Notify::new());" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 773; end_line = 773;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let allow_terminate = Arc::new(Notify::new());" };
  { source = "core/src/unified_exec/oneshot_tests.rs"; line = 17; end_line = 17;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = Arc::new(process);" };
  { source = "core/src/unified_exec/process.rs"; line = 137; end_line = 137;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output_drained = Arc::new(Notify::new());" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 562; end_line = 562;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = Arc::new(process);" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 703; end_line = 703;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "block-head"; terminator = "semicolon";
    text = "let initial_exec_command_active = Arc::new(AtomicBool::new(true));" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 445; end_line = 445;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output_buffer = Arc::new(tokio::sync::Mutex::new(buffered_outp\
      ut));" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 446; end_line = 446;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output_notify = Arc::new(Notify::new());" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 492; end_line = 492;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = Arc::new(session);" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 617; end_line = 617;
    pattern_kind = "ident"; inner_kind = "bare-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let process = Arc::new(process);" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 779; end_line = 779;
    pattern_kind = "ident"; inner_kind = "sync-primitive";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output_buffer = Arc::new(tokio::sync::Mutex::new(OutputBuffers\
      ::default()));" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 902; end_line = 909;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exited_process = Arc::new( crate::unified_exec::process_tests:\
      :remote_process( codex_exec_server::WriteStatus::Accepted, None, c\
      odex_sandboxing::SandboxType::None, ) .await, );" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 914; end_line = 921;
    pattern_kind = "ident"; inner_kind = "call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let live_process = Arc::new( crate::unified_exec::process_tests::r\
      emote_process( codex_exec_server::WriteStatus::Accepted, None, cod\
      ex_sandboxing::SandboxType::None, ) .await, );" };
]
