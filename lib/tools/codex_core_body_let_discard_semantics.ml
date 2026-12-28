(* Completeness deepening round 44 (2026-12-25, tools
   line): body-level remaining discard-pattern let
   bindings [let _ = <initializer>;] / [let _<name> =
   <initializer>;] (453 occurrences over 15 of
   the 18 owning crates; see
   codex_body_let_discard_semantics for the census
   definition, the 64,250 primary-lens total and
   the shared semantic core).  This module bodies
   the core share: 88 occurrences (test-file 45; core/tools
   61, core/unified_exec 27)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([underscore] /
   [underscore-ident]), init_kind (initializer head
   form), context (what immediately precedes the
   binding), terminator ([semicolon] /
   [try-semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap:
   OCaml spells these [let _ = ..] / [ignore (..)]
   and [let _name = ..] but has no deterministic
   drop for the held form; registered only, no
   replacement. *)

open Codex_body_let_discard_semantics

let bodied_occurrences = 88

let all_occurrences : let_discard list = [

  { source = "core/src/tools/code_mode/delegate.rs"; line = 253; end_line = 253;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = response_tx.send(response);" };

  { source = "core/src/tools/code_mode/delegate.rs"; line = 283; end_line = 284;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = response_tx .send(Err(\"code mode nested tool cal\
      l cancelled\".to_string()));" };

  { source = "core/src/tools/code_mode/delegate.rs"; line = 329; end_line = 329;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = response_tx.send(response);" };

  { source = "core/src/tools/code_mode/delegate.rs"; line = 530; end_line = 530;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = shutdown_tx.send(());" };

  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 140; end_line = 140;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _starting = broker.mark_cell_ready_for_dispatch(&cell\
      _id, None);" };

  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 147; end_line = 147;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _untraced = tracing::Dispatch::new(tracing::subscribe\
      r::NoSubscriber::default());" };

  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 148; end_line = 148;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _subscriber = tracing::subscriber::set_default(subscr\
      iber);" };

  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 153; end_line = 157;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _worker = broker.start_turn_worker( Arc::new(session)\
      , step, Arc::new(tokio::sync::Mutex::new(TurnDiffTracker::new(\
      ))), );" };

  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 251; end_line = 251;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _starting = broker.mark_cell_ready_for_dispatch(&cell\
      _id, None);" };

  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 252; end_line = 256;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _worker = broker.start_turn_worker( Arc::clone(&sessi\
      on), StepContext::for_test(Arc::clone(&turn)), Arc::new(tokio:\
      :sync::Mutex::new(TurnDiffTracker::new())), );" };

  { source = "core/src/tools/code_mode/mod.rs"; line = 273; end_line = 273;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = session.shutdown().await;" };

  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 760; end_line = 762;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = session .refresh_runtime_config(current_config, n\
      ext_config.clone()) .await;" };

  { source = "core/src/tools/handlers/mod.rs"; line = 179; end_line = 179;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _guard = AbsolutePathBufGuard::new(base_path);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1524; end_line = 1524;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = config.features.enable(Feature::MultiAgentV2);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1541; end_line = 1541;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = expect_text_output(spawn_output);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1612; end_line = 1612;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = config.features.enable(Feature::MultiAgentV2);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1698; end_line = 1698;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = config.features.enable(Feature::MultiAgentV2);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1715; end_line = 1715;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = expect_text_output(spawn_output);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1759; end_line = 1759;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = config.features.enable(Feature::MultiAgentV2);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1776; end_line = 1776;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = expect_text_output(spawn_output);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1800; end_line = 1800;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = expect_text_output(interrupt_output);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1831; end_line = 1831;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = config.features.enable(Feature::MultiAgentV2);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1887; end_line = 1887;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = config.features.enable(Feature::MultiAgentV2);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1955; end_line = 1955;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = config.features.enable(Feature::MultiAgentV2);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2121; end_line = 2121;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = config.features.enable(Feature::MultiAgentV2);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2174; end_line = 2174;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = config.features.enable(Feature::MultiAgentV2);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2713; end_line = 2717;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = thread .thread .submit(Op::Shutdown {}) .await .e\
      xpect(\"shutdown should submit\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2763; end_line = 2767;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = thread .thread .submit(Op::Shutdown {}) .await .e\
      xpect(\"shutdown should submit\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2841; end_line = 2845;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = thread .thread .submit(Op::Shutdown {}) .await .e\
      xpect(\"shutdown should submit\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2878; end_line = 2882;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = manager .agent_control() .shutdown_live_agent(age\
      nt_id) .await .expect(\"shutdown agent\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2926; end_line = 2930;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = manager .agent_control() .shutdown_live_agent(age\
      nt_id) .await .expect(\"shutdown resumed agent\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3443; end_line = 3447;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = thread .thread .submit(Op::Shutdown {}) .await .e\
      xpect(\"shutdown should submit\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3481; end_line = 3485;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = thread .thread .submit(Op::Shutdown {}) .await .e\
      xpect(\"shutdown should submit\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3501; end_line = 3505;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = thread .thread .submit(Op::Shutdown {}) .await .e\
      xpect(\"shutdown should submit\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3506; end_line = 3508;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = timeout(Duration::from_secs(1), status_rx.changed\
      ()) .await .expect(\"shutdown status should arrive\");" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3567; end_line = 3567;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = expect_text_output(spawn_output);" };

  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4621; end_line = 4625;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = manager .agent_control() .shutdown_live_agent(par\
      ent_thread_id) .await .expect(\"parent shutdown should succeed\
      \");" };

  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 469; end_line = 477;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = refresh_missing_requested_connectors( session, tu\
      rn, mcp, auth, &plugin.app_connector_ids, plugin.id.as_str(), \
      ) .await;" };

  { source = "core/src/tools/handlers/tool_search.rs"; line = 408; end_line = 408;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = index_tx.send(Some(index));" };

  { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 29; end_line = 29;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = started.send(());" };

  { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 30; end_line = 30;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = wait.recv();" };

  { source = "core/src/tools/network_approval.rs"; line = 108; end_line = 108;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.finish();" };

  { source = "core/src/tools/network_approval.rs"; line = 1024; end_line = 1025;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self .store_call_outcome(&owner_call.registration\
      _id, \"rejected by user\".to_string());" };

  { source = "core/src/tools/network_approval_tests.rs"; line = 122; end_line = 122;
    pattern_kind = "underscore-ident"; init_kind = "literal";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut _queued_registration = None;" };

  { source = "core/src/tools/network_approval_tests.rs"; line = 821; end_line = 832;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _registration = service.register_call(ActiveNetworkAp\
      provalCall { registration_id: \"registration-1\".to_string(), \
      turn_id: \"turn-1\".to_string(), root_turn_id: Some(\"issuing-\
      root\".to_string()), trigger: expected.clone(), tool_name: too\
      l_name.clone(), command: \"curl https://example.com\".to_strin\
      g(), environment_id: \"remote\".to_string(), permission_profil\
      e: PermissionProfile::workspace_write(), environments: TurnEnv\
      ironmentSnapshot::default(), cancellation_token: CancellationT\
      oken::new(), });" };

  { source = "core/src/tools/parallel.rs"; line = 327; end_line = 327;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _nested_blocker = nested_blocker;" };

  { source = "core/src/tools/parallel.rs"; line = 328; end_line = 328;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _message_admission = message_admission?;" };

  { source = "core/src/tools/parallel.rs"; line = 463; end_line = 463;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _reservation = call_state.invocation.take();" };

  { source = "core/src/tools/parallel.rs"; line = 665; end_line = 665;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.finish();" };

  { source = "core/src/tools/parallel.rs"; line = 750; end_line = 750;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _untraced = tracing::Dispatch::new(tracing::subscribe\
      r::NoSubscriber::default());" };

  { source = "core/src/tools/parallel.rs"; line = 858; end_line = 858;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _untraced = tracing::Dispatch::new(tracing::subscribe\
      r::NoSubscriber::default());" };

  { source = "core/src/tools/parallel.rs"; line = 859; end_line = 859;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _subscriber_guard = tracing::subscriber::set_default(\
      subscriber);" };

  { source = "core/src/tools/parallel.rs"; line = 922; end_line = 922;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _execution_gate_guard = execution_gate_guard;" };

  { source = "core/src/tools/parallel_trace_tests.rs"; line = 61; end_line = 62;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _interest_cache_guard = tracing::Dispatch::new(tracin\
      g::subscriber::NoSubscriber::default());" };

  { source = "core/src/tools/parallel_trace_tests.rs"; line = 63; end_line = 63;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _subscriber_guard = tracing::subscriber::set_default(\
      subscriber);" };

  { source = "core/src/tools/registry.rs"; line = 1227; end_line = 1227;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = state.handler_started_at.set(Instant::now());" };

  { source = "core/src/tools/registry_tests.rs"; line = 1355; end_line = 1355;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _stopped = self.stopped.clone().drop_guard();" };

  { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 19; end_line = 19;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _untraced = tracing::Dispatch::new(tracing::subscribe\
      r::NoSubscriber::default());" };

  { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 21; end_line = 21;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _subscriber = tracing::subscriber::set_default(subscr\
      iber);" };

  { source = "core/src/tools/user_messaging.rs"; line = 101; end_line = 101;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = state.delivered_assistant_message.set(delivery);" };

  { source = "core/src/tools/user_messaging.rs"; line = 146; end_line = 146;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = session.record_delivered_assistant_message(messag\
      e);" };

  { source = "core/src/unified_exec/async_watcher.rs"; line = 155; end_line = 155;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _publication = publication;" };

  { source = "core/src/unified_exec/async_watcher.rs"; line = 163; end_line = 163;
    pattern_kind = "underscore"; init_kind = "field-access";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = network_denial_monitor.await;" };

  { source = "core/src/unified_exec/async_watcher.rs"; line = 165; end_line = 165;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _interaction_guard = interaction_lock.lock_owned().aw\
      ait;" };

  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 97; end_line = 97;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _steer = elicitations.on_user_steer(&Arc::default());" };

  { source = "core/src/unified_exec/mod_tests.rs"; line = 247; end_line = 247;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.terminate_started.send(true);" };

  { source = "core/src/unified_exec/oneshot.rs"; line = 30; end_line = 30;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.process.set(Arc::clone(process));" };

  { source = "core/src/unified_exec/oneshot.rs"; line = 60; end_line = 60;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _cancel_on_drop = context.cancellation_token.clone().\
      drop_guard();" };

  { source = "core/src/unified_exec/oneshot.rs"; line = 92; end_line = 92;
    pattern_kind = "underscore"; init_kind = "field-access";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = execution.await;" };

  { source = "core/src/unified_exec/process.rs"; line = 213; end_line = 213;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = state.wait_for(|state| state.has_exited).await;" };

  { source = "core/src/unified_exec/process.rs"; line = 286; end_line = 286;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = process_handle.terminate().await;" };

  { source = "core/src/unified_exec/process.rs"; line = 512; end_line = 512;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = state_rx.wait_for(|state| state.has_exited).await\
      ;" };

  { source = "core/src/unified_exec/process.rs"; line = 589; end_line = 589;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = output_tx.send(bytes);" };

  { source = "core/src/unified_exec/process.rs"; line = 627; end_line = 627;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = output_tx.send(bytes);" };

  { source = "core/src/unified_exec/process.rs"; line = 663; end_line = 663;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = process.terminate().await;" };

  { source = "core/src/unified_exec/process.rs"; line = 683; end_line = 683;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _close_output = close_output;" };

  { source = "core/src/unified_exec/process.rs"; line = 693; end_line = 693;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = output_tx.send(chunk);" };

  { source = "core/src/unified_exec/process_manager.rs"; line = 315; end_line = 315;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = network_approval.finish();" };

  { source = "core/src/unified_exec/process_manager.rs"; line = 496; end_line = 496;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _cancel_on_drop = dropped.clone().drop_guard();" };

  { source = "core/src/unified_exec/process_manager.rs"; line = 735; end_line = 737;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = finish_deferred_network_approval_after_process_ex\
      it(deferred_network_approval) .await;" };

  { source = "core/src/unified_exec/process_manager.rs"; line = 1017; end_line = 1017;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _interaction_guard = locked_process.interaction_lock(\
      ).lock_owned().await;" };

  { source = "core/src/unified_exec/process_manager.rs"; line = 1395; end_line = 1395;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _reservation = reservation;" };

  { source = "core/src/unified_exec/process_manager.rs"; line = 1799; end_line = 1799;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = tokio::time::timeout_at(drain_deadline, process.w\
      ait_for_exit()).await;" };

  { source = "core/src/unified_exec/process_manager.rs"; line = 1816; end_line = 1816;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = receiver.wait_for(|paused| !*paused).await;" };

  { source = "core/src/unified_exec/process_manager.rs"; line = 1824; end_line = 1824;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = receiver.changed().await;" };

  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 922; end_line = 922;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _interaction_guard = exited_process.interaction_lock(\
      ).lock_owned().await;" };

  { source = "core/src/unified_exec/process_tests.rs"; line = 58; end_line = 58;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.cleanup.send(Cleanup::Terminate);" };

  { source = "core/src/unified_exec/process_tests.rs"; line = 101; end_line = 101;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.cleanup.send(Cleanup::AbandonStart);" };
]
