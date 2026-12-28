(* Completeness deepening round 44 (2026-12-25, tools
   line): body-level remaining discard-pattern let
   bindings [let _ = <initializer>;] / [let _<name> =
   <initializer>;] (453 occurrences over 15 of
   the 18 owning crates; see
   codex_body_let_discard_semantics for the census
   definition, the 64,250 primary-lens total and
   the shared semantic core).  This module bodies
   the remaining crates share: 174 occurrences (test-file 65;
   apply-patch 2, code-mode 10, code-mode-host 38, code-mode-
   protocol 1, code-mode-runtime 52, ext/goal 15, file-search
   10, file-system 2, file-watcher 18, git-utils 22, shell-
   command 4)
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

let bodied_occurrences = 174

let all_occurrences : let_discard list = [

  { source = "apply-patch/src/standalone_executable.rs"; line = 14; end_line = 14;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _argv0 = args.next();" };

  { source = "apply-patch/src/standalone_executable.rs"; line = 80; end_line = 80;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = stdout.flush();" };

  { source = "code-mode-host/src/grpc/delegate.rs"; line = 37; end_line = 37;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _permit = session.delegate_permit()?;" };

  { source = "code-mode-host/src/grpc/delegate.rs"; line = 93; end_line = 93;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _permit = session.delegate_permit()?;" };

  { source = "code-mode-host/src/grpc/mod.rs"; line = 108; end_line = 108;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _permit = self.state.request_permit()?;" };

  { source = "code-mode-host/src/grpc/mod.rs"; line = 164; end_line = 164;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _permit = self.state.control_permit()?;" };

  { source = "code-mode-host/src/grpc/mod.rs"; line = 173; end_line = 173;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _permit = self.state.request_permit()?;" };

  { source = "code-mode-host/src/grpc/mod.rs"; line = 192; end_line = 192;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _permit = self.state.control_permit()?;" };

  { source = "code-mode-host/src/grpc/mod.rs"; line = 214; end_line = 214;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _permit = self.state.control_permit()?;" };

  { source = "code-mode-host/src/grpc/mod.rs"; line = 268; end_line = 268;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "block-head"; terminator = "semicolon";
    text = "let _request_permit = request_permit;" };

  { source = "code-mode-host/src/grpc/mod.rs"; line = 283; end_line = 283;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = sender.send(event).await;" };

  { source = "code-mode-host/src/grpc/mod.rs"; line = 323; end_line = 323;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _permit = self.state.request_permit()?;" };

  { source = "code-mode-host/src/grpc/mod.rs"; line = 354; end_line = 354;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _permit = self.state.control_permit()?;" };

  { source = "code-mode-host/src/grpc/mod.rs"; line = 365; end_line = 365;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _permit = self.state.control_permit()?;" };

  { source = "code-mode-host/src/grpc/mod.rs"; line = 386; end_line = 386;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _permit = self.state.request_permit()?;" };

  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 169; end_line = 171;
    pattern_kind = "underscore-ident"; init_kind = "tuple-paren";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _reserved_permits = (0..MAX_IN_FLIGHT_REQUESTS - 1) .\
      map(|_| host.state.request_permit().expect(\"reserve request p\
      ermit\")) .collect::<Vec<_>>();" };

  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 172; end_line = 181;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _execution_permit = tokio::time::timeout(Duration::fr\
      om_secs( 2), async { loop { if let Ok(permit) = host.state.req\
      uest_permit() { return permit; } tokio::task::yield_now().awai\
      t; } }) .await .expect(\"execution outcome should be buffered \
      before dropping its unread stream\");" };

  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 343; end_line = 354;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _unrelated = host .subscribe_to_tool_calls(Request::n\
      ew(proto::SubscribeToToolCallsRequest { heartbeat_interval_s: \
      0, session_id: session_id.clone(), tool_names: vec![proto::Too\
      lName { name: \"other\".to_string(), namespace: None, }], })) \
      .await .unwrap() .into_inner();" };

  { source = "code-mode-host/src/grpc/routing.rs"; line = 79; end_line = 82;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = invocation.response.send(Err( \"code-mode tool su\
      bscription closed before returning tool output\" .to_string(),\
       ));" };

  { source = "code-mode-host/src/grpc/routing.rs"; line = 233; end_line = 233;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = response.send(result);" };

  { source = "code-mode-host/src/grpc/routing.rs"; line = 246; end_line = 251;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.send_event_now( proto::session_event::Event:\
      :ToolCallCancelled(proto::ToolCallCancelled { invocation_id: i\
      nvocation_id.to_string(), }), None, );" };

  { source = "code-mode-host/src/grpc/session.rs"; line = 161; end_line = 161;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = session.shutdown().await;" };

  { source = "code-mode-host/src/grpc/session.rs"; line = 202; end_line = 202;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = session.shutdown().await;" };

  { source = "code-mode-host/src/grpc/session.rs"; line = 371; end_line = 371;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = session.terminate(CellId::new(cell_id).into()).aw\
      ait;" };

  { source = "code-mode-host/src/grpc/session.rs"; line = 426; end_line = 433;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.send_event_now( proto::session_event::Event:\
      :CellClosed(proto::CellClosed { execution_id: execution.execut\
      ion_id, cell_id: cell_id.to_string(), final_tool_call_sequence\
      : execution.tool_call_sequence, }), Some(execution.permit), );" };

  { source = "code-mode-host/src/process_metrics.rs"; line = 54; end_line = 54;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = sender.send(result);" };

  { source = "code-mode-host/src/transport_tests.rs"; line = 20; end_line = 22;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _client = TcpStream::connect(local_addr) .await .expe\
      ct(\"gRPC test client should connect\");" };

  { source = "code-mode-host/tests/grpc.rs"; line = 189; end_line = 189;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = admitted_tx.send(());" };

  { source = "code-mode-host/tests/grpc.rs"; line = 723; end_line = 723;
    pattern_kind = "underscore"; init_kind = "field-access";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = initial_response.await;" };

  { source = "code-mode-host/tests/grpc.rs"; line = 966; end_line = 966;
    pattern_kind = "underscore"; init_kind = "field-access";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = first_wait.await;" };

  { source = "code-mode-host/tests/grpc.rs"; line = 1447; end_line = 1447;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _replacement = HostHarness::start(&listen_url).await?\
      ;" };

  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 225; end_line = 229;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _server = tokio_util::task::AbortOnDropHandle::new(to\
      kio::spawn(async move { axum::serve(listener, app) .await .exp\
      ect(\"routing test server\"); }));" };

  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 42; end_line = 46;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _server = AbortOnDropHandle::new(tokio::spawn( Server\
      ::builder() .add_service(CodeModeHostServer::new(GrpcCodeModeH\
      ost::new())) .serve_with_incoming(incoming), ));" };

  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 89; end_line = 93;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _server = AbortOnDropHandle::new(tokio::spawn( Server\
      ::builder() .add_service(service) .serve_with_incoming(tokio_s\
      tream::once(Ok::<_, std::io::Error>(server))), ));" };

  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 173; end_line = 177;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _server = AbortOnDropHandle::new(tokio::spawn( Server\
      ::builder() .add_service(service) .serve_with_incoming(TcpList\
      enerStream::new(listener)), ));" };

  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 297; end_line = 301;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _server = AbortOnDropHandle::new(tokio::spawn(async m\
      ove { axum::serve(listener, app) .await .expect(\"recovery tes\
      t host\"); }));" };

  { source = "code-mode-host/tests/stdio.rs"; line = 125; end_line = 125;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = self.events_tx.send(CallbackEvent::Started(tool_n\
      ame));" };

  { source = "code-mode-host/tests/stdio.rs"; line = 131; end_line = 133;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _ = self .events_tx .send(CallbackEvent::Started(tool\
      _name.clone()));" };

  { source = "code-mode-host/tests/stdio.rs"; line = 155; end_line = 157;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self .events_tx .send(CallbackEvent::CellClosed(c\
      ell_id.clone()));" };

  { source = "code-mode-host/tests/stdio.rs"; line = 589; end_line = 589;
    pattern_kind = "underscore"; init_kind = "field-access";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = first_wait.await;" };

  { source = "code-mode-protocol/src/json_schema_types/type_expression.rs"; line = 60; end_line = 60;
    pattern_kind = "underscore"; init_kind = "macro";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = write!(bytes, \"{self}\");" };

  { source = "code-mode-runtime/src/cell_actor/callbacks.rs"; line = 72; end_line = 72;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = runtime_tx.send(command);" };

  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 73; end_line = 73;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = failure_tx.send(reason);" };

  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 104; end_line = 104;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = failure_tx.send(reason);" };

  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 125; end_line = 125;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = failure_tx.send(reason);" };

  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 204; end_line = 204;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = response_tx.send(Err(CellError::Busy));" };

  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 341; end_line = 341;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = runtime_control_tx.send(RuntimeControlCommand::Co\
      ntinue);" };

  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 546; end_line = 546;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = observer_tx.send(Ok(event));" };

  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 568; end_line = 568;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = runtime_control_tx.send(control);" };

  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 571; end_line = 571;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = runtime_tx.send(RuntimeCommand::ObservePendingFro\
      ntier);" };

  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 582; end_line = 582;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = runtime_tx.send(RuntimeCommand::Terminate);" };

  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 583; end_line = 583;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = runtime_control_tx.send(RuntimeControlCommand::Te\
      rminate);" };

  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 584; end_line = 584;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = runtime_terminate_handle.terminate_execution();" };

  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 249; end_line = 249;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = failure_tx.send(reason);" };

  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 299; end_line = 299;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = response_tx.send(Err(CellError::Closed));" };

  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 304; end_line = 304;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = response_tx.send(Err(CellError::Closed));" };

  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 308; end_line = 308;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = response_tx.send(Err(CellError::Closed));" };

  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 322; end_line = 322;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = response_tx.send(Ok(event.clone()));" };

  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 71; end_line = 76;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = event_tx.blocking_send(RuntimeEvent::ToolCall { i\
      d, name: tool_name, kind: tool_kind, input, });" };

  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 155; end_line = 157;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = state .event_tx .blocking_send(RuntimeEvent::Cont\
      entItem(item));" };

  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 185; end_line = 187;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = state .event_tx .blocking_send(RuntimeEvent::Cont\
      entItem(image_item));" };

  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 189; end_line = 191;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = state .event_tx .blocking_send(RuntimeEvent::Cont\
      entItem(OutputItem::InputText { text }));" };

  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 306; end_line = 309;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = state.event_tx.blocking_send(RuntimeEvent::Notify\
       { call_id: state.tool_call_id.clone(), text, });" };

  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 352; end_line = 352;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = state.event_tx.blocking_send(RuntimeEvent::YieldR\
      equested);" };

  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 24; end_line = 24;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = done_tx.send(result);" };

  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 116; end_line = 116;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _runtime_guard = runtime_handle.enter();" };

  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 145; end_line = 145;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _ = event_tx.blocking_send(RuntimeEvent::ThreadPanick\
      ed);" };

  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 217; end_line = 217;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _ = event_tx.blocking_send(RuntimeEvent::Started);" };

  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 297; end_line = 297;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _ = event_tx.blocking_send(RuntimeEvent::Pending);" };

  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 330; end_line = 333;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = event_tx.blocking_send(RuntimeEvent::Result { sto\
      red_value_writes, error_text, });" };

  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 384; end_line = 384;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = failure_tx.send(reason);" };

  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 46; end_line = 46;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = runtime_command_tx.send(RuntimeCommand::TimeoutFi\
      red { id: timeout_id });" };

  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 94; end_line = 94;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = callback.call(&tc, receiver, &[]);" };

  { source = "code-mode-runtime/src/service.rs"; line = 211; end_line = 211;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = response_tx.send(response);" };

  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 78; end_line = 78;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.events_tx.send(DelegateEvent::NotificationSt\
      arted);" };

  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 80; end_line = 80;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = self.events_tx.send(DelegateEvent::NotificationCa\
      ncelled);" };

  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 87; end_line = 89;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self .events_tx .send(DelegateEvent::CellClosed(c\
      ell_id.clone()));" };

  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 119; end_line = 119;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.events_tx.send(DelegateEvent::ToolStarted);" };

  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 127; end_line = 127;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = self.events_tx.send(DelegateEvent::ToolCancelled)\
      ;" };

  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 142; end_line = 142;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self.events_tx.send(DelegateEvent::NotificationSt\
      arted);" };

  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 145; end_line = 145;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = self.events_tx.send(DelegateEvent::NotificationCa\
      ncelled);" };

  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 151; end_line = 153;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self .events_tx .send(DelegateEvent::CellClosed(c\
      ell_id.clone()));" };

  { source = "code-mode-runtime/src/service_tests.rs"; line = 64; end_line = 64;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _time_guard = hold_virtual_time();" };

  { source = "code-mode-runtime/src/service_tests.rs"; line = 154; end_line = 154;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _time_guard = hold_virtual_time();" };

  { source = "code-mode-runtime/src/service_tests.rs"; line = 189; end_line = 189;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _time_guard = hold_virtual_time();" };

  { source = "code-mode-runtime/src/service_tests.rs"; line = 273; end_line = 273;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _time_guard = hold_virtual_time();" };

  { source = "code-mode-runtime/src/service_tests.rs"; line = 327; end_line = 327;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _time_guard = hold_virtual_time();" };

  { source = "code-mode-runtime/src/service_tests.rs"; line = 407; end_line = 407;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _time_guard = hold_virtual_time();" };

  { source = "code-mode-runtime/src/service_tests.rs"; line = 438; end_line = 438;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _time_guard = hold_virtual_time();" };

  { source = "code-mode-runtime/src/service_tests.rs"; line = 470; end_line = 470;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = released.blocking_recv();" };

  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 199; end_line = 205;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _failure_watcher = self.inner.cell_tasks.spawn(async \
      move { if let Err(err) = task.await { task_failure_handler(for\
      mat!( \"code-mode cell {failed_cell_id} task failed: {err}\" )\
      ); } });" };

  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 72; end_line = 72;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = failure_tx.send(reason);" };

  { source = "code-mode-runtime/src/ui/watchdog.rs"; line = 140; end_line = 140;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = thread.join();" };

  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 219; end_line = 220;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _permit = self.completion_permits.acquire().await .ma\
      p_err(|_| \"code-mode completion queue is closed\".to_string()\
      )?;" };

  { source = "code-mode/src/grpc_session/callbacks_tests.rs"; line = 101; end_line = 105;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _capacity = session .completion_permits .acquire_many\
      (MAX_IN_FLIGHT_COMPLETIONS as u32) .await .expect(\"fill deliv\
      ery window\");" };

  { source = "code-mode/src/grpc_session/mod.rs"; line = 332; end_line = 332;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = wait_for_watch(inner.request_shutdown()).await;" };

  { source = "code-mode/src/grpc_session/mod.rs"; line = 490; end_line = 492;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = std::panic::catch_unwind(AssertUnwindSafe(|| { de\
      legate.cell_closed(&cell_id); }));" };

  { source = "code-mode/src/grpc_session/mod.rs"; line = 519; end_line = 519;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _state = self.state.lock().unwrap_or_else(PoisonError\
      ::into_inner);" };

  { source = "code-mode/src/grpc_session/operations.rs"; line = 135; end_line = 140;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _watcher = preempt.map(|signal| { inner.watch_yield( \
      signal, grpc::yield_observation_request::Observation::Executio\
      nId(execution_id), ) });" };

  { source = "code-mode/src/grpc_session/operations.rs"; line = 220; end_line = 220;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = started_tx.send(Err(error));" };

  { source = "code-mode/src/grpc_session/operations.rs"; line = 299; end_line = 299;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = response_tx.send(outcome);" };

  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 177; end_line = 184;
    pattern_kind = "underscore-ident"; init_kind = "macro";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _opening_permit = tokio::select! { biased; _ = self.s\
      hutdown_requested.cancelled() => { return Err(SHUTDOWN_ERROR.i\
      nto()); } permit = self.opening_permit.acquire() => permit .ma\
      p_err(|_| \"gRPC code-mode session opening coordinator closed\
      \".to_string())?, };" };

  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 223; end_line = 223;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = wait_for_watch(binding.session.inner.request_shut\
      down()).await;" };

  { source = "ext/goal/src/api.rs"; line = 121; end_line = 124;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _goal_state_permit = runtime .goal_state_permit() .aw\
      ait .map_err(GoalServiceError::Internal)?;" };

  { source = "ext/goal/src/extension.rs"; line = 479; end_line = 481;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let _ = runtime .accounting_state() .record_token_usage(t\
      urn_store.level_id(), &token_usage.total_token_usage);" };

  { source = "ext/goal/src/metrics.rs"; line = 76; end_line = 80;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = client.counter( GOAL_CREATED_METRIC, 1, &[(\"reas\
      oning_effort\", label)], );" };

  { source = "ext/goal/src/metrics.rs"; line = 87; end_line = 87;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = metrics_client.counter(GOAL_RESUMED_METRIC, 1, &[\
      ]);" };

  { source = "ext/goal/src/metrics.rs"; line = 131; end_line = 131;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = metrics_client.counter(counter, 1, &[]);" };

  { source = "ext/goal/src/metrics.rs"; line = 132; end_line = 132;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = metrics_client.histogram(GOAL_TOKEN_COUNT_METRIC,\
       goal.tokens_used, &status_tag);" };

  { source = "ext/goal/src/metrics.rs"; line = 133; end_line = 137;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = metrics_client.histogram( GOAL_DURATION_SECONDS_M\
      ETRIC, goal.time_used_seconds, &status_tag, );" };

  { source = "ext/goal/src/runtime.rs"; line = 235; end_line = 238;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self .inner .accounting_state .mark_current_turn_\
      goal_active(goal.goal_id.clone());" };

  { source = "ext/goal/src/runtime.rs"; line = 295; end_line = 295;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let _goal_state_permit = self.goal_state_permit().await?;" };

  { source = "ext/goal/src/runtime.rs"; line = 450; end_line = 450;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-close-brace"; terminator = "try-semicolon";
    text = "let _goal_state_permit = self.goal_state_permit().await?;" };

  { source = "ext/goal/src/runtime.rs"; line = 560; end_line = 563;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _accounting_permit = accounting .progress_accounting_\
      permit() .await .map_err(|err| err.to_string())?;" };

  { source = "ext/goal/src/runtime.rs"; line = 622; end_line = 625;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _accounting_permit = accounting .progress_accounting_\
      permit() .await .map_err(|err| err.to_string())?;" };

  { source = "ext/goal/src/tool.rs"; line = 200; end_line = 200;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _ = invocation.function_arguments()?;" };

  { source = "ext/goal/src/tool.rs"; line = 226; end_line = 229;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _goal_state_permit = runtime .goal_state_permit() .aw\
      ait .map_err(FunctionCallError::RespondToModel)?;" };

  { source = "ext/goal/src/tool.rs"; line = 363; end_line = 371;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "try-semicolon";
    text = "let _accounting_permit = self .accounting_state .progress\
      _accounting_permit() .await .map_err(|err| { FunctionCallError\
      ::Fatal(format!( \"goal progress accounting semaphore closed: \
      {err}\" )) })?;" };

  { source = "file-search/src/lib.rs"; line = 166; end_line = 169;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = self .inner .work_tx .send(WorkSignal::QueryUpdat\
      ed(pattern_text.to_string()));" };

  { source = "file-search/src/lib.rs"; line = 176; end_line = 176;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = self.inner.work_tx.send(WorkSignal::Shutdown);" };

  { source = "file-search/src/lib.rs"; line = 202; end_line = 202;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = notify_tx.send(WorkSignal::NucleoNotify);" };

  { source = "file-search/src/lib.rs"; line = 440; end_line = 440;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = inner.work_tx.send(WorkSignal::WalkComplete);" };

  { source = "file-search/src/lib.rs"; line = 536; end_line = 536;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = inner.work_tx.send(WorkSignal::WalkComplete);" };

  { source = "file-search/src/lib_tests.rs"; line = 282; end_line = 282;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = reporter.wait_for_complete(Duration::from_secs(5)\
      );" };

  { source = "file-search/src/lib_tests.rs"; line = 298; end_line = 298;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = notify_tx.send(WorkSignal::NucleoNotify);" };

  { source = "file-search/src/lib_tests.rs"; line = 599; end_line = 599;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = tx.send(result);" };

  { source = "file-search/src/matcher_tests.rs"; line = 14; end_line = 14;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = notify_tx.send(WorkSignal::NucleoNotify);" };

  { source = "file-search/src/snapshot.rs"; line = 183; end_line = 183;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = pattern.indices(haystack, matcher, &mut indices);" };

  { source = "file-system/src/lib.rs"; line = 682; end_line = 682;
    pattern_kind = "underscore"; init_kind = "tuple-paren";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = (path, contents, sandbox);" };

  { source = "file-system/src/local_logs.rs"; line = 39; end_line = 82;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "try-semicolon";
    text = "let _ = self .initialized .get_or_try_init(|| async { let\
       path = self.path.clone(); tokio::task::spawn_blocking(move ||\
       { let mut builder = std::fs::DirBuilder::new(); builder.recur\
      sive(true); #[cfg(unix)] { use std::os::unix::fs::DirBuilderEx\
      t; builder.mode(0o700); } builder.create(&path)?; #[cfg(unix)]\
       let directory = { use std::os::unix::fs::MetadataExt; let dir\
      ectory = std::fs::File::open(&path)?; directory.try_lock_share\
      d()?; let locked = directory.metadata()?; let current = std::f\
      s::metadata(&path)?; if !locked.is_dir() || (current.dev(), cu\
      rrent.ino()) != (locked.dev(), locked.ino()) { return Err(io::\
      Error::new( io::ErrorKind::NotFound, \"log directory changed d\
      uring initialization\", )); } directory }; Ok::<_, io::Error>(\
      LocalLogsDirLock { #[cfg(unix)] _cleanup_lock: directory, }) }\
      ) .await .map_err(io::Error::other)? }) .await?;" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 34; end_line = 34;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _filtered = filtered.register_path(cache.to_owned(), \
      true);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 35; end_line = 35;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _other = other.register_path(cache.to_owned(), true);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 63; end_line = 63;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _cache = subscriber.register_path(requested.clone(), \
      true);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 64; end_line = 64;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _skills = subscriber.register_path(skills.clone(), tr\
      ue);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 236; end_line = 236;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _first = subscriber.register_path(skills.clone(), fal\
      se);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 237; end_line = 237;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _second = subscriber.register_path(skills.clone(), fa\
      lse);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 238; end_line = 238;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _third = subscriber.register_path(skills.clone(), tru\
      e);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 239; end_line = 239;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _fourth = subscriber.register_path(other_skills.clone\
      (), true);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 303; end_line = 303;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _registration = subscriber.register_path(missing_file\
      , false);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 442; end_line = 442;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _skills = skills_subscriber.register_path(path(\"/tmp\
      /skills\"), true);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 443; end_line = 443;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _plugins = plugins_subscriber.register_path(path(\"/t\
      mp/plugins\"), true);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 470; end_line = 470;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _registration = subscriber.register_path(path(\"/tmp/\
      skills\"), false);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 493; end_line = 493;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _registration = subscriber.register_path(skill_file, \
      false);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 518; end_line = 518;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _registration = subscriber.register_path(missing_file\
      .clone(), false);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 552; end_line = 552;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _registration = subscriber.register_path(missing_file\
      .clone(), false);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 595; end_line = 595;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _registration = subscriber.register_path(skills_dir.c\
      lone(), false);" };

  { source = "file-watcher/src/file_watcher_tests.rs"; line = 638; end_line = 638;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _registration = subscriber.register_path(path(\"/tmp/\
      skills\"), true);" };

  { source = "file-watcher/src/lib.rs"; line = 416; end_line = 416;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = raw_tx_clone.send(res);" };

  { source = "git-utils/src/apply.rs"; line = 48; end_line = 48;
    pattern_kind = "underscore-ident"; init_kind = "plain-path";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _guard = tmpdir;" };

  { source = "git-utils/src/apply.rs"; line = 343; end_line = 343;
    pattern_kind = "underscore-ident"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _code = out.status.code().unwrap_or(-1);" };

  { source = "git-utils/src/apply.rs"; line = 628; end_line = 628;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = run(root, &[\"git\", \"init\"]);" };

  { source = "git-utils/src/apply.rs"; line = 629; end_line = 629;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = run(root, &[\"git\", \"config\", \"user.email\", \
      \"codex@example.com\"]);" };

  { source = "git-utils/src/apply.rs"; line = 630; end_line = 630;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = run(root, &[\"git\", \"config\", \"user.name\", \
      \"Codex\"]);" };

  { source = "git-utils/src/apply.rs"; line = 672; end_line = 672;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _g = env_lock().lock().unwrap();" };

  { source = "git-utils/src/apply.rs"; line = 691; end_line = 691;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _g = env_lock().lock().unwrap();" };

  { source = "git-utils/src/apply.rs"; line = 696; end_line = 696;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = run(root, &[\"git\", \"add\", \"file.txt\"]);" };

  { source = "git-utils/src/apply.rs"; line = 697; end_line = 697;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = run(root, &[\"git\", \"commit\", \"-m\", \"seed\"\
      ]);" };

  { source = "git-utils/src/apply.rs"; line = 714; end_line = 714;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _g = env_lock().lock().unwrap();" };

  { source = "git-utils/src/apply.rs"; line = 731; end_line = 731;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _g = env_lock().lock().unwrap();" };

  { source = "git-utils/src/apply.rs"; line = 736; end_line = 736;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = run(root, &[\"git\", \"add\", \"file.txt\"]);" };

  { source = "git-utils/src/apply.rs"; line = 737; end_line = 737;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = run(root, &[\"git\", \"commit\", \"-m\", \"seed\"\
      ]);" };

  { source = "git-utils/src/apply.rs"; line = 767; end_line = 767;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _g = env_lock().lock().unwrap();" };

  { source = "git-utils/src/apply.rs"; line = 772; end_line = 772;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = run(root, &[\"git\", \"add\", \"file.txt\"]);" };

  { source = "git-utils/src/apply.rs"; line = 773; end_line = 773;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = run(root, &[\"git\", \"commit\", \"-m\", \"seed\"\
      ]);" };

  { source = "git-utils/src/apply.rs"; line = 812; end_line = 812;
    pattern_kind = "underscore-ident"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _g = env_lock().lock().unwrap();" };

  { source = "git-utils/src/diff_tests.rs"; line = 247; end_line = 247;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = gate.write_all(b\"go\\n\");" };

  { source = "git-utils/src/diff_tests.rs"; line = 257; end_line = 257;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = self.ready.write_all(b\"stop\\n\");" };

  { source = "git-utils/src/git_process.rs"; line = 27; end_line = 27;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = kill_process_group(self.process_id);" };

  { source = "git-utils/src/git_process_tests.rs"; line = 128; end_line = 130;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-attribute"; terminator = "semicolon";
    text = "let _ = std::process::Command::new(\"kill\") .args([\"-KI\
      LL\", &child_pid]) .status();" };

  { source = "git-utils/src/git_process_tests.rs"; line = 132; end_line = 137;
    pattern_kind = "underscore"; init_kind = "function-call";
    context = "after-attribute"; terminator = "semicolon";
    text = "let _ = std::process::Command::new(\"taskkill\") .args([\
      \"/PID\", &child_pid, \"/T\", \"/F\"]) .stdin(Stdio::null()) .\
      stdout(Stdio::null()) .stderr(Stdio::null()) .status();" };

  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 265; end_line = 265;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = child.kill();" };

  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 266; end_line = 266;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let _ = child.wait();" };

  { source = "shell-command/src/parse_command.rs"; line = 2279; end_line = 2279;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = tokens.next();" };

  { source = "shell-command/src/parse_command.rs"; line = 2293; end_line = 2293;
    pattern_kind = "underscore"; init_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let _ = tokens.next();" };
]
