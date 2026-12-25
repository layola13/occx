(*
   Completeness deepening round 50 (2026-12-25, tools line):
   body-level remaining self-receiver let bindings
   [let <pat> = self.<member>...;] (465 occurrences over 17 of
   the 18 owning crates; see
   codex_body_let_self_receiver_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core). This module bodies the core 101 occurrences (test-file 1; core/tools 77, core/unified_exec 24) semantic 1:1,
   each occurrence a record of source, line, end_line,
   pattern_kind ([ident] / [mut-ident] / [tuple] / [struct]),
   member_kind ([field] / [method] / [self-clone] /
   [tuple-field]), context (what immediately precedes the
   binding), terminator ([semicolon]) and binding text
   verbatim with whitespace outside string literals collapsed
   (comments dropped where collapsing would let them swallow
   code), in source order. ococ overlap: OCaml records and
   objects spell receiver access without a Rust [self]
   surface; registered only, no replacement.
*)

open Codex_body_let_self_receiver_semantics

let bodied_occurrences = 101

let all_occurrences : self_receiver_let list = [
  { source = "core/src/tools/approvals.rs"; line = 515; end_line = 515;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let source = self.source;" };
  { source = "core/src/tools/approvals.rs"; line = 557; end_line = 557;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let config = self.get_config().await;" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 219; end_line = 219;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let dispatch_rx = self.dispatch_rx.clone();" };
  { source = "core/src/tools/code_mode/execute_handler.rs"; line = 135; end_line = 140;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = self.build_request( call_id.clone(), &code, code\
      _mode_schema_options(&step_context.turn.config), &prefixes, )?\
      ;" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 125; end_line = 125;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let error = self.availability.as_ref().err()?;" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 164; end_line = 164;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let session = self.session().await?;" };
  { source = "core/src/tools/context.rs"; line = 219; end_line = 219;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let wall_time_seconds = self.wall_time.as_secs_f64();" };
  { source = "core/src/tools/context.rs"; line = 287; end_line = 287;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let wall_time_seconds = self.wall_time.as_secs_f64();" };
  { source = "core/src/tools/context.rs"; line = 641; end_line = 641;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let wall_time_seconds = self.wall_time.as_secs_f64();" };
  { source = "core/src/tools/context.rs"; line = 661; end_line = 661;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let header = self.response_header();" };
  { source = "core/src/tools/context.rs"; line = 665; end_line = 665;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut policy = self.model_output_policy();" };
  { source = "core/src/tools/context.rs"; line = 666; end_line = 666;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut output = self.truncated_output_with_policy(policy);" };
  { source = "core/src/tools/control_tool_analytics.rs"; line = 31; end_line = 31;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let invocation = self.invocation;" };
  { source = "core/src/tools/events.rs"; line = 388; end_line = 388;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let content = self.format_exec_output_for_model(&output, ctx);" };
  { source = "core/src/tools/events.rs"; line = 404; end_line = 404;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = self.format_exec_output_for_model(&output, ctx)\
      ;" };
  { source = "core/src/tools/events.rs"; line = 411; end_line = 411;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = self.format_exec_output_for_model(&output, ctx)\
      ;" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 109; end_line = 109;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let turn = self.turn.upgrade()?;" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 209; end_line = 209;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let retained = self.lock_bodies();" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 364; end_line = 365;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let fresh = self.pending_wrapper_origins.remove(origin) || sel\
      f.seen_ids.observe_call_id(origin);" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 393; end_line = 394;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let needs_cell_slot = self.cells.len() >= MAX_PENDING_EXECUTED\
      _TOOL_CALLS && !self.cells.contains_key(cell_id);" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 399; end_line = 399;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let output_cells = self.output_cells.values().collect::<HashSe\
      t<_>>();" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 400; end_line = 412;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let finished_cell = self.cells.iter().find_map(|(id, cell)| { \
      (id != cell_id && (needs_cell_slot || !cell.pending_calls.is_e\
      mpty()) && matches!( cell.completion, CellCompletion::Complete\
       | CellCompletion::Incomplete ) && !output_cells.contains(id))\
       .then(|| (id.clone(), cell.pending_calls.len())) });" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 573; end_line = 573;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let state = self.lock_state();" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 606; end_line = 606;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.lock_state();" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 637; end_line = 637;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let enabled = self.captures_result_bodies || include_general_m\
      etadata;" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 638; end_line = 638;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = self.lock_state();" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 666; end_line = 666;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let permit = self.reserve_direct_call()?;" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 706; end_line = 706;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = self.lock_state();" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 730; end_line = 730;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let retained = self.retained_direct_metadata_bytes.load(Orderi\
      ng::Relaxed);" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 770; end_line = 770;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut state = self.lock_state();" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 815; end_line = 815;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.lock_state();" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 874; end_line = 874;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.lock_state();" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 944; end_line = 944;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut state = self.lock_state();" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 1003; end_line = 1003;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.lock_state();" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 1014; end_line = 1014;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.lock_state();" };
  { source = "core/src/tools/executed_tool_calls.rs"; line = 1047; end_line = 1047;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.lock_state();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata.rs"; line = 135; end_line = 135;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.lock_state();" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 35; end_line = 35;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.lock_state();" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 120; end_line = 120;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let hunks = self.parser.push_delta(delta).ok()?;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 163; end_line = 163;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = self.pending.take();" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 101; end_line = 101;
    pattern_kind = "ident"; member_kind = "tuple-field";
    context = "block-head"; terminator = "semicolon";
    text = "let arguments = self.0.environment_arguments(&invocation.paylo\
      ad)?;" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 119; end_line = 119;
    pattern_kind = "ident"; member_kind = "tuple-field";
    context = "block-head"; terminator = "semicolon";
    text = "let tool_name = self.0.tool_name();" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 210; end_line = 210;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let agent_plugin = self.definition.agent_plugin_spec_bytes.is_\
      some();" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 410; end_line = 410;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let server = self.tool_info().server_name();" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 625; end_line = 625;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let tool = self.tool_info();" };
  { source = "core/src/tools/handlers/multi_agents_v2/followup_task.rs"; line = 23; end_line = 23;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self.handle_call(invocation, &mut analytics).awai\
      t;" };
  { source = "core/src/tools/handlers/multi_agents_v2/list_agents.rs"; line = 24; end_line = 24;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self.handle_call(invocation).await;" };
  { source = "core/src/tools/handlers/multi_agents_v2/send_message.rs"; line = 23; end_line = 23;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = self.handle_call(invocation, &mut analytics).awai\
      t;" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 99; end_line = 99;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let cached = self.cached();" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 119; end_line = 119;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut cached = self.cached();" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 284; end_line = 284;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let search_name = self.tool_name();" };
  { source = "core/src/tools/handlers/unified_exec/preparation.rs"; line = 83; end_line = 83;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox_permissions = self.permissions.sandbox_permissions\
      ;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 198; end_line = 199;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let use_original_detail = self.options.unified_image_budget ||\
       can_request_original_detail && matches!(detail, Some(ViewImag\
      eDetail::Original));" };
  { source = "core/src/tools/multi_agent_tool.rs"; line = 96; end_line = 96;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let tool_name = self.handler.tool_name();" };
  { source = "core/src/tools/multi_agent_tool.rs"; line = 104; end_line = 104;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut spec = self.handler.spec();" };
  { source = "core/src/tools/network_approval.rs"; line = 96; end_line = 96;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let calls = self.calls.upgrade()?;" };
  { source = "core/src/tools/network_approval.rs"; line = 274; end_line = 274;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let notified = self.notify.notified();" };
  { source = "core/src/tools/network_approval.rs"; line = 453; end_line = 453;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let permit = self.prompt_permit.take();" };
  { source = "core/src/tools/network_approval.rs"; line = 529; end_line = 529;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let approved_hosts = self.session_approved_hosts.lock().await.\
      clone();" };
  { source = "core/src/tools/network_approval.rs"; line = 830; end_line = 830;
    pattern_kind = "tuple"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (pending, is_owner) = self.get_or_create_pending_approval(\
      pending_key.clone());" };
  { source = "core/src/tools/parallel.rs"; line = 151; end_line = 151;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let recorder = self.session.services.executed_tool_calls.clone\
      ();" };
  { source = "core/src/tools/parallel.rs"; line = 152; end_line = 152;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let context_ids = self.session.context_ids.clone();" };
  { source = "core/src/tools/parallel.rs"; line = 156; end_line = 162;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let future = self.handle_tool_call_with_source( step_context, \
      call, source, cancellation_token, Arc::clone(&call_state), );" };
  { source = "core/src/tools/parallel.rs"; line = 245; end_line = 263;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let work_timing = self.timing.and_then(|timing| match &source \
      { ToolCallSource::Direct | ToolCallSource::DirectPlaintextMess\
      age => { let work = turn .turn_timing_state .direct_tool_timin\
      gs .start_turn_direct_call( &call.call_id, &turn.sub_id, timin\
      g.batch, started, turn.turn_timing_state.snapshot_path(started\
      ), ); Some((timing.gate, work)) } ToolCallSource::CodeMode { .\
      . } => None, });" };
  { source = "core/src/tools/parallel.rs"; line = 596; end_line = 596;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let started_at = self.started_at.take()?;" };
  { source = "core/src/tools/registry.rs"; line = 464; end_line = 464;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut spec = self.runtime.code_mode_spec()?;" };
  { source = "core/src/tools/registry.rs"; line = 604; end_line = 604;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut tool = self.prepare_tool(runtime, exposure);" };
  { source = "core/src/tools/registry.rs"; line = 629; end_line = 629;
    pattern_kind = "mut-ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut tool = self.prepare_tool(runtime, exposure);" };
  { source = "core/src/tools/registry.rs"; line = 658; end_line = 658;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let tool = self.prepare_tool(runtime, exposure);" };
  { source = "core/src/tools/registry.rs"; line = 778; end_line = 778;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut names = self.tools.keys().cloned().collect::<Vec<_>>()\
      ;" };
  { source = "core/src/tools/registry.rs"; line = 798; end_line = 798;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let tool = self.tools.get(&name.clone().with_default_namespace\
      ())?;" };
  { source = "core/src/tools/router.rs"; line = 336; end_line = 344;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let retain_native_call = self.registry .registered_tool(&tool_\
      name) .is_some_and(|tool| { tool.native_review == NativeReview\
      ::Required || tool.runtime.mcp_tool_info().is_some_and(|info| \
      { codex_tools::has_encrypted_arguments(&info.tool.input_schema\
      ) }) });" };
  { source = "core/src/tools/runtimes/apply_patch.rs"; line = 168; end_line = 168;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remote = self.uses_executor_managed_process_sandbox(req);" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 578; end_line = 578;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let executor_managed = self.uses_executor_managed_process_sand\
      box(req);" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 644; end_line = 653;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let launch = self.manager.open_session_with_exec_env( req.rese\
      rvation.id(), ctx, request, managed_network, req.exec_server_e\
      nv_config.clone(), req.shell_snapshot.clone(), windows_sandbox\
      _proxy_settings_mode, prepared, );" };
  { source = "core/src/tools/spec_plan.rs"; line = 151; end_line = 151;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let features = self.turn_context.config.features.get();" };
  { source = "core/src/tools/user_messaging.rs"; line = 151; end_line = 151;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = self.post_tool_use_payload.as_ref()?;" };
  { source = "core/src/unified_exec/process.rs"; line = 204; end_line = 204;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let has_exited = self.state_rx.borrow().has_exited;" };
  { source = "core/src/unified_exec/process.rs"; line = 212; end_line = 212;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut state = self.state_rx.clone();" };
  { source = "core/src/unified_exec/process.rs"; line = 220; end_line = 220;
    pattern_kind = "ident"; member_kind = "field";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let exit_code = self.state_rx.borrow().exit_code;" };
  { source = "core/src/unified_exec/process.rs"; line = 358; end_line = 358;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let guard = self.output.output_buffer.lock().await;" };
  { source = "core/src/unified_exec/process.rs"; line = 388; end_line = 388;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let aggregated = self.snapshot_output().await;" };
  { source = "core/src/unified_exec/process.rs"; line = 400; end_line = 400;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let executor_reported_denial = self.state_rx.borrow().sandbox_\
      denied;" };
  { source = "core/src/unified_exec/process.rs"; line = 401; end_line = 401;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let sandbox_type = self.sandbox_type().unwrap_or(SandboxType::\
      None);" };
  { source = "core/src/unified_exec/process.rs"; line = 406; end_line = 406;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let exit_code = self.exit_code().unwrap_or(-1);" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 444; end_line = 444;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut store = self.process_store.lock().await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 463; end_line = 463;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut store = self.process_store.lock().await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 553; end_line = 554;
    pattern_kind = "tuple"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (attempt, mut deferred_network_approval) = self.open_sessi\
      on_with_sandbox(&request, context).await?;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 994; end_line = 994;
    pattern_kind = "ident"; member_kind = "method";
    context = "block-head"; terminator = "semicolon";
    text = "let result = self.write_stdin_inner(context, request).await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1021; end_line = 1021;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let store = self.process_store.lock().await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1253; end_line = 1253;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut store = self.process_store.lock().await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1302; end_line = 1302;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut store = self.process_store.lock().await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1905; end_line = 1905;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let store = self.process_store.lock().await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1911; end_line = 1911;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut store = self.process_store.lock().await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1931; end_line = 1931;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let store = self.process_store.lock().await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1945; end_line = 1945;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let store = self.process_store.lock().await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1965; end_line = 1965;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let store = self.process_store.lock().await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1980; end_line = 1980;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut store = self.process_store.lock().await;" };
  { source = "core/src/unified_exec/shell_snapshot.rs"; line = 46; end_line = 46;
    pattern_kind = "ident"; member_kind = "method";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let user_shell = self.user_shell();" };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 81; end_line = 81;
    pattern_kind = "mut-ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let mut context = self.sandbox.clone();" };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 127; end_line = 127;
    pattern_kind = "ident"; member_kind = "field";
    context = "block-head"; terminator = "semicolon";
    text = "let bypassed = self.launch_permissions.requires_escalated_perm\
      issions();" };
]
