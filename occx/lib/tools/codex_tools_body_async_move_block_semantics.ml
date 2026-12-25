(* Completeness deepening round 35 (2026-12-25, tools
   line): body-level [async move] blocks (417
   occurrences over the 18 owning crates; see
   codex_body_async_move_block_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies
   the remaining crates' share: 124 occurrences
   (test-file 59;
   code-mode 19, code-mode-host 35, code-mode-protocol 3, code-mode-runtime 24, ext/goal 12, file-system 6, file-watcher 1, git-utils 24) semantic 1:1, each occurrence a record
   of source, line, end_line, context (what immediately
   precedes the block), suffix (what immediately
   follows it) and block text verbatim with whitespace
   outside string literals collapsed (line comments
   keep their terminating newline), in source order.
   ococ overlap: none (OCaml has no Rust [async move]
   surface); registered only, no replacement. *)

open Codex_body_async_move_block_semantics

let bodied_occurrences = 124

let all_occurrences : async_move_block list = [
  { source = "code-mode-host/src/grpc/delegate.rs"; line = 32; end_line = 78;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let session = self .session .upgrade() .ok_or_else(|| \"code-mode session is \
      closed\".to_string())?; let _permit = session.delegate_permit()?; let execution_id = session \
      .execution_id(invocation.cell_id.as_str(), &cancellation) .await?; let input_json = invocation \
      .input .as_ref() .map(serde_json::to_vec) .transpose() .map_err(|error| format!(\"failed to \
      encode code-mode tool input: {error}\"))?; let invocation_id = Uuid::new_v4(); let (response, \
      receiver) = oneshot::channel(); session .dispatch_tool( invocation, execution_id, \
      invocation_id, input_json, response, &cancellation, ) .await?; let mut pending = \
      PendingToolCall { session: Arc::clone(&session), id: Some(invocation_id), }; let result = \
      tokio::select! { biased; result = receiver => result .map_err(|_| \"code-mode client closed \
      before returning tool output\".to_string())?, _ = cancellation.cancelled() => { Err(\"code mode \
      delegate request cancelled\".to_string()) } _ = session.closed.cancelled() => { Err(\"code-mode \
      session closed before returning tool output\".to_string()) } }; if result.is_ok() { pending.id \
      = None; } result }" };
  { source = "code-mode-host/src/grpc/delegate.rs"; line = 88; end_line = 110;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let session = self .session .upgrade() .ok_or_else(|| \"code-mode session is \
      closed\".to_string())?; let _permit = session.delegate_permit()?; let execution_id = session \
      .execution_id(cell_id.as_str(), &cancellation) .await?; let notification_id = Uuid::new_v4(); \
      session .send_event( proto::session_event::Event::Notification(proto::Notification { \
      notification_id: notification_id.to_string(), execution_id, cell_id: cell_id.to_string(), \
      call_id, text, }), &cancellation, ) .await }" };
  { source = "code-mode-host/src/grpc/events.rs"; line = 41; end_line = 67;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { loop { let event = tokio::select! { _ = writer_closed.cancelled() => return, event \
      = receiver.recv() => match event { Some(event) => event, None => return, }, }; let QueuedEvent \
      { message, _queue_permit, _cell_permit, } = event; tokio::select! { _ = \
      writer_closed.cancelled() => return, result = output.send(Ok(message)) => { if result.is_err() \
      { writer_closed.cancel(); return; } } } drop(_queue_permit); drop(_cell_permit); } }" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 267; end_line = 287;
    context = "call:tokio::spawn"; suffix = "instrument";
    text =
      "async move { let _request_permit = request_permit; tokio::select! { biased; _ = sender.closed() \
      => {} response = started.initial_response() => { // Freeze timing before conversion or \
      transport backpressure.\nlet code_mode_host_duration = received_at.elapsed(); let event = \
      response.and_then(|response| { let response = \
      response.with_code_mode_host_duration(code_mode_host_duration); let outcome = \
      conversions::execution_outcome(response) .map_err(|error| error.to_string())?; \
      Ok(proto::ExecuteEvent { event: Some(proto::execute_event::Event::Outcome(outcome)), }) \
      }).map_err(Status::internal); let _ = sender.send(event).await; } _ = \
      session.closed.cancelled() => {} } }" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 417; end_line = 423;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.process_metrics .as_ref() .ok_or_else(|| Status::unimplemented(\"process \
      metrics are unsupported\"))? .sample() .await }" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 569; end_line = 580;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { blocked_session .dispatch_tool( invocation(&blocked_cell, \"slow\"), \
      \"execution-backpressure\".to_string(), Uuid::new_v4(), /*input_json*/ None, response, \
      &blocked_cancellation, ) .await }" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 55; end_line = 85;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { tokio::select! { _ = sender.closed() => {} _ = closed.cancelled() => return, } if \
      let Some(session) = session.upgrade() { let abandoned = { let mut state = \
      session.state.lock().unwrap_or_else(PoisonError::into_inner); state .subscriptions \
      .retain(|subscription| subscription.id != id); state .pending_invocations .extract_if(|_, \
      invocation| invocation.subscription_id == id) .map(|(_, invocation)| invocation) \
      .collect::<Vec<_>>() }; if !abandoned.is_empty() { // A buffered call may never have reached \
      the client. Closing\n// the lease avoids replaying a possibly delivered invocation\n// or \
      leaving an unfillable execution-sequence gap.\nsession.closed.cancel(); } for invocation in \
      abandoned { let _ = invocation.response.send(Err( \"code-mode tool subscription closed before \
      returning tool output\" .to_string(), )); } } }" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 160; end_line = 162;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { sender.reserve_owned().await.map(|permit| (id, permit)) }" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 153; end_line = 163;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { tokio::select! { _ = events.closed() => {} _ = session.closed.cancelled() => {} } \
      if let Some(host) = host.upgrade() { host.close_lease(id, &session).await; } else { let _ = \
      session.shutdown().await; } }" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 370; end_line = 372;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let _ = session.terminate(CellId::new(cell_id).into()).await; }" };
  { source = "code-mode-host/src/grpc_transport.rs"; line = 47; end_line = 55;
    context = "closure"; suffix = "comma";
    text =
      "async move { if request.version() != Version::HTTP_2 && (request.method() != Method::GET || \
      request.uri().path() != \"/healthz\") { return Err(StatusCode::HTTP_VERSION_NOT_SUPPORTED); } \
      Ok(next.run(request).await) }" };
  { source = "code-mode-host/tests/capacity.rs"; line = 42; end_line = 51;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.started.add_permits(1); tokio::select! { permit = self.release.acquire() => { \
      permit.map_err(|error| error.to_string())?.forget(); \
      Ok(CodeModeToolResult::from(json!(\"done\"))) } _ = cancellation.cancelled() => \
      Err(\"cancelled\".to_string()), } }" };
  { source = "code-mode-host/tests/grpc.rs"; line = 184; end_line = 193;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let mut wait = session.wait(request, /*preempt*/ None); match \
      wait.as_mut().now_or_never() { Some(result) => result, None => { let _ = admitted_tx.send(()); \
      wait.await } } }" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 69; end_line = 76;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { if request.uri().path().ends_with(\"/OpenSession\") && count.fetch_add(1, \
      Ordering::SeqCst) < failures { return response.map(axum::body::Body::from); } \
      next.run(request).await }" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 81; end_line = 85;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, app) .await .expect(\"admission test server\"); }" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 119; end_line = 131;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { // Drop the first connection with unread HTTP/2 bytes to send TCP RST.\n// Serve \
      the next connection normally; no timer or launcher mock is needed.\nlet (mut stream, _) = \
      listener.accept().await?; stream.read_exact(&mut [0]).await?; drop(stream); let app = \
      axum::Router::new().fallback_service( grpc::code_mode_host_server::CodeModeHostServer::new( \
      codex_code_mode_host::GrpcCodeModeHost::new(), ), ); axum::serve(listener, app).await }" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 174; end_line = 221;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let opening = request.uri().path().ends_with(\"/OpenSession\"); let route = \
      request.headers().get(\"x-code-mode-route\"); let token = if opening { assert_eq!( route, None, \
      \"a new admission must not inherit any session's route\" ); match admissions.fetch_add(1, \
      Ordering::SeqCst) { 0 => { // Even a rejected admission can carry response metadata. The\n// \
      next attempt must still be free to select another backend.\nlet mut response = \
      tonic::Status::resource_exhausted(\"full\").into_http::<Body>(); response .headers_mut() \
      .insert(\"x-code-mode-route\", \"rejected\".parse().unwrap()); return response; } 1 => \"a\", _ \
      => \"b\", } } else { route .expect(\"every session RPC needs its routing token\") .to_str() \
      .unwrap() }; let index = match token { \"a\" => 0, \"b\" => 1, _ => panic!(\"unexpected routing \
      token\"), }; if token == \"a\" && request.uri().path().ends_with(\"/Execute\") && let \
      Some(error) = rejection.lock().unwrap().as_ref() { executions.fetch_add(1, Ordering::SeqCst); \
      return error.clone().into_http::<Body>(); } let mut response: Response = \
      backends[index].clone().call(request).await.unwrap(); if opening { response .headers_mut() \
      .insert(\"x-code-mode-route\", [\"a\", \"b\"][index].parse().unwrap()); } response }" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 225; end_line = 229;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, app) .await .expect(\"routing test server\"); }" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 57; end_line = 62;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { tonic::transport::Server::builder() \
      .add_service(grpc::code_mode_host_server::CodeModeHostServer::new(host)) \
      .serve_with_incoming(incoming) .await }" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 129; end_line = 143;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { tonic::transport::Server::builder() .add_service( \
      grpc::code_mode_host_server::CodeModeHostServer::with_interceptor( \
      codex_code_mode_host::GrpcCodeModeHost::new(), |_request| { \
      Err(tonic::Status::failed_precondition( \"collector is misconfigured\", )) }, ), ) \
      .serve_with_incoming(TcpListenerStream::new(listener)) .await }" };
  { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 174; end_line = 179;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { tonic::transport::Server::builder() \
      .add_service(grpc::code_mode_host_server::CodeModeHostServer::new(host)) \
      .serve_with_incoming(TcpListenerStream::new(listener)) .await }" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 98; end_line = 106;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let (mut client, _) = listener.accept().await?; drop(listener); match \
      tokio::io::copy_bidirectional(&mut client, &mut host).await { Ok(_) => Ok(()), Err(err) if \
      err.kind() == ErrorKind::ConnectionReset => Ok(()), Err(err) => Err(err), } }" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 271; end_line = 292;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { if rpc.uri().path().ends_with(\"/OpenSession\") { let host = if opens.fetch_add(1, \
      Ordering::SeqCst) == 0 { initial_host } else { replacement_host }; if host == Client { // No \
      resource limits were requested, so ignoring the output mode\n// leaves an empty \
      OpenSessionRequest in one uncompressed gRPC \
      frame.\nrpc.headers_mut().remove(\"content-length\"); *rpc.body_mut() = Body::from(&[0_u8; \
      5][..]); } } else if rpc.uri().path().ends_with(\"/Execute\") && opens.load(Ordering::SeqCst) \
      == 1 { return Status::not_found(\"session was lost\").into_http::<Body>(); } else if \
      rpc.uri().path().ends_with(\"/SubscribeToToolCalls\") { subscriptions.fetch_add(1, \
      Ordering::SeqCst); } next.run(rpc).await }" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 297; end_line = 301;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { axum::serve(listener, app) .await .expect(\"recovery test host\"); }" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 73; end_line = 88;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { self.started.add_permits(/*n*/ 1); tokio::select! { _ = cancellation.cancelled() \
      => { self.cancelled.add_permits(/*n*/ 1); Err(\"notification cancelled\".to_string()) } permit \
      = self.release.acquire() => { permit .map_err(|_| \"notification release closed\".to_string())? \
      .forget(); self.delivered.add_permits(/*n*/ 1); Ok(()) } } }" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 153; end_line = 160;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { execute( &executing, request(r#\"notify(\"notice\"); text(\"done\");\"#), \
      execution_delegate, ) .await }" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 224; end_line = 236;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { waiting .wait( WaitRequest { cell_id: cell_id(\"1\"), yield_time_ms: 5_000, \
      max_output_tokens: None, }, /*preempt*/ None, ) .await .map_err(anyhow::Error::msg) }" };
  { source = "code-mode-host/tests/settled.rs"; line = 43; end_line = 48;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { tokio::select! { _ = self.release.notified() => \
      Ok(CodeModeToolResult::from(json!(\"slow\"))), _ = cancellation.cancelled() => \
      Err(\"cancelled\".to_string()), } }" };
  { source = "code-mode-host/tests/stdio.rs"; line = 110; end_line = 141;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let tool_name = invocation.tool_name.name.clone(); if tool_name == \
      \"tool_call_barrier\" { let permit = self .slow_tool_started .acquire() .await .map_err(|_| \
      \"slow tool barrier closed\".to_string())?; permit.forget(); return \
      Ok(CodeModeToolResult::from(json!({ \"tool\": tool_name }))); } if tool_name == \
      \"tool_call_slow\" { self.slow_cancellation .set(cancellation_token) .expect(\"slow tool runs \
      once\"); let _ = self.events_tx.send(CallbackEvent::Started(tool_name)); \
      self.slow_tool_started.add_permits(1); // The client can drop the callback as soon as it \
      cancels the token.\n// The test observes the token independently of this future.\nreturn \
      std::future::pending().await; } let _ = self .events_tx \
      .send(CallbackEvent::Started(tool_name.clone())); let permit = self .fast_tool_release \
      .acquire() .await .map_err(|_| \"fast tool release closed\".to_string())?; permit.forget(); \
      Ok(CodeModeToolResult::from(json!({ \"tool\": tool_name }))) }" };
  { source = "code-mode-host/tests/stdio.rs"; line = 575; end_line = 586;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { wait_session .wait( WaitRequest { cell_id: wait_cell_id, yield_time_ms: 60_000, \
      max_output_tokens: None, }, /*preempt*/ None, ) .await }" };
  { source = "code-mode-host/tests/stdio.rs"; line = 684; end_line = 695;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { wait_session .wait( WaitRequest { cell_id: wait_cell_id, yield_time_ms: 60_000, \
      max_output_tokens: None, }, /*preempt*/ None, ) .await }" };
  { source = "code-mode-host/tests/stdio.rs"; line = 1054; end_line = 1065;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { wait_a_session .wait( WaitRequest { cell_id: wait_a_cell, yield_time_ms: 60_000, \
      max_output_tokens: None, }, /*preempt*/ None, ) .await }" };
  { source = "code-mode-host/tests/stdio.rs"; line = 1068; end_line = 1079;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { wait_b_session .wait( WaitRequest { cell_id: wait_b_cell, yield_time_ms: 60_000, \
      max_output_tokens: None, }, /*preempt*/ None, ) .await }" };
  { source = "code-mode-host/tests/support/large_tool_delegate.rs"; line = 24; end_line = 38;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { if invocation.tool_name == ToolName::plain(\"fast\") { return \
      Ok(CodeModeToolResult::from(json!({ \"value\": \"isolated\" }))); } \
      assert_eq!(invocation.tool_name, ToolName::plain(\"large\")); self.started.add_permits(/*n*/ \
      1); self.release .acquire() .await .map_err(|_| \"large tool release closed\".to_string())? \
      .forget(); Ok(CodeModeToolResult::from( json!({ \"value\": \"x\".repeat(8 * 1024 * 1024) }), )) \
      }" };
  { source = "code-mode-host/tests/support/recording_delegate.rs"; line = 40; end_line = 40;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(result) }" };
  { source = "code-mode-protocol/src/session.rs"; line = 117; end_line = 121;
    context = "argument"; suffix = "close-paren";
    text =
      "async move { initial_response_rx .await .map_err(|_| \"exec runtime ended \
      unexpectedly\".to_string()) }" };
  { source = "code-mode-protocol/src/session.rs"; line = 128; end_line = 132;
    context = "argument"; suffix = "close-paren";
    text =
      "async move { initial_response_rx .await .map_err(|_| \"exec runtime ended \
      unexpectedly\".to_string())? }" };
  { source = "code-mode-protocol/src/session.rs"; line = 182; end_line = 185;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { cancellation_token.cancelled().await; Err(\"code mode nested tools are \
      unavailable\".to_string()) }" };
  { source = "code-mode-runtime/src/cell_actor/callbacks.rs"; line = 28; end_line = 41;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { let callback = AssertUnwindSafe(async move { host.notify(call_id, text, \
      cancellation_token).await }) .catch_unwind() .await; match callback { Ok(Ok(())) => {} \
      Ok(Err(err)) => warn!(\"failed to deliver code mode notification: {err}\"), Err(_) => \
      report_task_failure( task_failure_handler.as_ref(), \"code mode notification task \
      panicked\".to_string(), ), } }" };
  { source = "code-mode-runtime/src/cell_actor/callbacks.rs"; line = 30; end_line = 30;
    context = "call:AssertUnwindSafe"; suffix = "close-paren";
    text =
      "async move { host.notify(call_id, text, cancellation_token).await }" };
  { source = "code-mode-runtime/src/cell_actor/callbacks.rs"; line = 52; end_line = 76;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { let id = invocation.id.clone(); let callback = AssertUnwindSafe(async move { \
      host.invoke_tool(invocation, cancellation_token).await }) .catch_unwind() .await; let (command, \
      failure_reason) = match callback { Ok(Ok(result)) => (RuntimeCommand::ToolResponse { id, result \
      }, None), Ok(Err(error_text)) => (RuntimeCommand::ToolError { id, error_text }, None), Err(_) \
      => { let failure_reason = \"code mode tool task panicked\".to_string(); ( \
      RuntimeCommand::ToolError { id, error_text: failure_reason.clone(), }, Some(failure_reason), ) \
      } }; let _ = runtime_tx.send(command); if let Some(failure_reason) = failure_reason { \
      report_task_failure(task_failure_handler.as_ref(), failure_reason); } }" };
  { source = "code-mode-runtime/src/cell_actor/callbacks.rs"; line = 55; end_line = 55;
    context = "call:AssertUnwindSafe"; suffix = "close-paren";
    text =
      "async move { host.invoke_tool(invocation, cancellation_token).await }" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 94; end_line = 94;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { initial_response_rx.await.unwrap_or(Err(CellError::Closed)) }" };
  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 368; end_line = 368;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { response_rx.await.unwrap_or(Err(CellError::Closed)) }" };
  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 372; end_line = 372;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(event) }" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 97; end_line = 104;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { // Tokio's blocking_send runs this same send future. Polling it first\n// proves \
      the full channel has registered this producer as a waiter.\nlet mut send = \
      std::pin::pin!(tx.send(RuntimeEvent::YieldRequested)); \
      assert!(futures::poll!(send.as_mut()).is_pending()); ready_tx.send(()).unwrap(); send.await }" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 44; end_line = 47;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { sleep.await; let _ = runtime_command_tx.send(RuntimeCommand::TimeoutFired { id: \
      timeout_id }); }" };
  { source = "code-mode-runtime/src/service.rs"; line = 198; end_line = 212;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let response = started .initial_event() .await .map_err(|error| error.to_string()) \
      .and_then(|event| { runtime_response( &response_cell_id, event, output_truncation, \
      max_output_tokens, ) }); let _ = response_tx.send(response); }" };
  { source = "code-mode-runtime/src/service.rs"; line = 273; end_line = 290;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { match pending_event.event().await { Ok(event) => \
      Ok(WaitOutcome::LiveCell(runtime_response( &cell_id, event, output_truncation, \
      max_output_tokens, )?)), Err(runtime::Error::MissingCell(_) | runtime::Error::ClosedCell(_)) => \
      { Ok(WaitOutcome::MissingCell(missing_cell_response( cell_id, output_truncation, \
      max_output_tokens, )?)) } Err(error) => Err(error.to_string()), } }" };
  { source = "code-mode-runtime/src/service.rs"; line = 294; end_line = 294;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Err(error.to_string()) }" };
  { source = "code-mode-runtime/src/service.rs"; line = 573; end_line = 579;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { Ok(WaitOutcome::MissingCell(missing_cell_response( cell_id, mode, \
      max_output_tokens, )?)) }" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 64; end_line = 67;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { cancellation_token.cancelled().await; Err(\"cancelled\".to_string()) }" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 77; end_line = 83;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let _ = self.events_tx.send(DelegateEvent::NotificationStarted); \
      cancellation_token.cancelled().await; let _ = \
      self.events_tx.send(DelegateEvent::NotificationCancelled); \
      self.notification_release.notified().await; Ok(()) }" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 118; end_line = 131;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let _ = self.events_tx.send(DelegateEvent::ToolStarted); tokio::select! { _ = \
      self.tool_release.notified() => { self.tool_finished.store(true, Ordering::Release); \
      Ok(CodeModeToolResult::from(serde_json::Value::Null)) } _ = cancellation_token.cancelled() => { \
      self.tool_finished.store(true, Ordering::Release); let _ = \
      self.events_tx.send(DelegateEvent::ToolCancelled); Err(\"cancelled\".to_string()) } } }" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 141; end_line = 147;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let _ = self.events_tx.send(DelegateEvent::NotificationStarted); \
      cancellation_token.cancelled().await; self.notification_finished.store(true, \
      Ordering::Release); let _ = self.events_tx.send(DelegateEvent::NotificationCancelled); \
      Err(\"cancelled\".to_string()) }" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 506; end_line = 506;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { shutdown_service.shutdown().await }" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 549; end_line = 549;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { terminating_service.terminate(cell_id(\"1\").into()).await }" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 97; end_line = 108;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { service .wait( WaitRequest { cell_id: cell_id(\"1\"), yield_time_ms: 60_000, \
      max_output_tokens: None, }, Some(wait_signal), ) .await }" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 125; end_line = 136;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { service .wait( WaitRequest { cell_id: cell_id(\"1\"), yield_time_ms: 60_000, \
      max_output_tokens: None, }, /*preempt*/ None, ) .await }" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 503; end_line = 508;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { tokio::select! { _ = self.tool_release.notified() => \
      Ok(CodeModeToolResult::from(JsonValue::Null)), _ = cancellation_token.cancelled() => \
      Err(\"cancelled\".to_string()), } }" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 199; end_line = 205;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { if let Err(err) = task.await { task_failure_handler(format!( \"code-mode cell \
      {failed_cell_id} task failed: {err}\" )); } }" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 314; end_line = 314;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { event.await.map_err(|error| actor_error(&cell_id, error)) }" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 44; end_line = 68;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { loop { let message = tokio::select! { biased; _ = inner.stopped.cancelled() => \
      return, message = stream.message() => message, }; match message { Ok(Some(message)) => { if let \
      Err(error) = handle(&inner, message) { inner.fail(error); return; } } Ok(None) => { \
      inner.fail(format!(\"gRPC code-mode {stream_name} closed unexpectedly\")); return; } Err(error) \
      => { inner.fail(deadline::failure(stream_name, error)); return; } } } }" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 136; end_line = 140;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { inner .complete_tool_call(invocation_id, CancellationToken::new(), Err(error)) \
      .await; }" };
  { source = "code-mode/src/grpc_session/callbacks_tests.rs"; line = 129; end_line = 138;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { started.notify_one(); finish.notified().await; Ok(Response::builder() \
      .header(\"content-type\", \"application/grpc\") .header(\"grpc-status\", \"0\") // An empty \
      protobuf CloseSessionResponse in a gRPC \
      frame.\n.body(Body::new(Full::new(Bytes::from_static(b\"\\0\\0\\0\\0\\0\")))) .expect(\"close \
      response\")) }" };
  { source = "code-mode/src/grpc_session/deadline_tests.rs"; line = 105; end_line = 113;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { startup(\"transport connection\", async { stalled_channel \
      .get_or_try_init(pending::<Result<usize, String>>) .await .copied() }) .await }" };
  { source = "code-mode/src/grpc_session/generation.rs"; line = 75; end_line = 80;
    context = "argument"; suffix = "close-paren";
    text =
      "async move { started .initial_response() .await .map(|response| \
      public_runtime_response(generation, response)) }" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 184; end_line = 187;
    context = "argument"; suffix = "close-paren";
    text =
      "async move { initial_response_claimed.store(true, Ordering::Release); \
      response_rx.await.expect(\"receive initial response\") }" };
  { source = "code-mode/src/grpc_session/generation_tests.rs"; line = 254; end_line = 254;
    context = "argument"; suffix = "close-paren";
    text =
      "async move { Ok(initial) }" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 532; end_line = 535;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { let result = inner.drive_shutdown().await; sender.send_replace(Some(result)); }" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 63; end_line = 69;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { if let Err(error) = session.terminate(cell_id.into()).await && \
      !session.stopped.is_cancelled() { debug!(\"abandoned code-mode execution termination raced \
      closure: {error}\"); } }" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 134; end_line = 145;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { let _watcher = preempt.map(|signal| { inner.watch_yield( signal, \
      grpc::yield_observation_request::Observation::ExecutionId(execution_id), ) }); inner \
      .drive_execution(request, ownership, started_tx, trace) .instrument(execute_span) .await; }" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 226; end_line = 246;
    context = "argument"; suffix = "close-paren";
    text =
      "async move { let closure = claim .session .state .lock() \
      .unwrap_or_else(PoisonError::into_inner) .mark_execution_ready(&claim.execution_id); match \
      closure { Ok(cell) => claim.session.report_closed_cell(cell), Err(error) => { \
      claim.session.fail(error.clone()); return Err(error); } } let response = response_rx .await \
      .map_err(|_| \"exec runtime ended unexpectedly\".to_string())??; claim.armed = false; \
      drop(claim); Ok(response) }" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 392; end_line = 405;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { yield_signal.cancelled().await; let Ok(mut client) = session.client() else { \
      return; }; if let Err(error) = deadline::startup(\"yield observation\", async move { \
      client.yield_observation(request).await.map(|_| ()) }) .await { // An older host may not \
      implement this RPC; the normal timeout still applies.\ndebug!(\"could not yield code-mode \
      observation early: {error}\"); } }" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 397; end_line = 399;
    context = "argument"; suffix = "close-paren";
    text =
      "async move { client.yield_observation(request).await.map(|_| ()) }" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 519; end_line = 543;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { let Ok(mut client) = session.client() else { return; }; let result = \
      deadline::request( &session, \"wait cancellation\", Duration::ZERO, \
      client.cancel_wait(session.request(grpc::CancelWaitRequest { session_id: session.id.clone(), \
      wait_id, })), ) .await; if let Err(error) = result && !session.stopped.is_cancelled() { \
      session.fail(format!( \"failed to retire canceled gRPC code-mode wait: {error}\" )); } \
      drop(permit); drop(slot); session.prune_wait_slots(); }" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 92; end_line = 100;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let binding = self.inner.binding_for_request(generation).await?; let delegate = \
      Arc::new(GenerationDelegate { delegate, generation: binding.generation, }); let started = \
      binding.session.execute(request, delegate, preempt).await?; \
      Ok(generation::public_started_cell(binding.generation, started)) }" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 109; end_line = 118;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let binding = self.inner.binding_for_request(generation).await?; let request = \
      WaitRequest { max_output_tokens: request.max_output_tokens, cell_id: \
      generation::remote_cell_id(binding.generation, &request.cell_id)?, yield_time_ms: \
      request.yield_time_ms, }; let outcome = binding.session.wait(request, preempt).await?; \
      Ok(generation::public_wait_outcome(binding.generation, outcome)) }" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 125; end_line = 137;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { // Cleanup must not replace the runtime and hide its loss from the next \
      request.\nlet binding = self .inner .binding() .ok_or_else(|| SHUTDOWN_ERROR.to_string())?; let \
      cell_id = generation::remote_cell_id(binding.generation, &request.cell_id)?; let outcome = \
      binding .session .terminate(TerminateRequest { cell_id, ..request }) .await?; \
      Ok(generation::public_wait_outcome(binding.generation, outcome)) }" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 260; end_line = 281;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { let opening_permit = match inner.opening_permit.acquire().await { Ok(permit) => \
      permit, Err(_) => { sender.send_replace(Some(Err( \"gRPC code-mode session opening coordinator \
      closed\".to_string(), ))); return; } }; let binding = inner .binding .lock() \
      .unwrap_or_else(PoisonError::into_inner) .take(); drop(opening_permit); let result = match \
      binding { Some(binding) => wait_for_watch(binding.session.inner.request_shutdown()).await, None \
      => Ok(()), }; sender.send_replace(Some(result)); }" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 123; end_line = 158;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { let kind = request.extensions().get::<GrpcCallKind>().copied(); let request = \
      request.map(|body| reqwest::Body::wrap_stream(body.into_data_stream())); let request = \
      reqwest::Request::try_from(request) .map_err(|error| \
      Status::invalid_argument(error.to_string()))?; let response = client .execute(request) .await \
      .map_err(|error| { // Sending can fail on DNS or a reset connection before\n// headers arrive. \
      Keep these distinct from RPC errors.\nlet mut status = if matches!( &error, \
      codex_http_client::HttpError::Request(error) if error.is_connect() || error.is_request() ) { \
      Status::unavailable(error.to_string()) } else { Status::unknown(error.to_string()) }; \
      status.set_source(Arc::new(error)); status })? .into_http_response(); if kind == \
      Some(GrpcCallKind::Admission) && response.status() == StatusCode::SERVICE_UNAVAILABLE { // A \
      503 cannot grant a lease. Leave headers and trailers for tonic\n// to read the gRPC status, or \
      infer Unavailable when it is absent.\nreturn Ok(response.map(|body| { \
      Body::new(body.map_frame(|frame| frame.map_data(|_| Bytes::new()))) })); } Ok::<_, \
      Status>(response.map(Body::new)) }" };
  { source = "ext/goal/src/extension.rs"; line = 109; end_line = 168;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let config = (self.goal_config)(input.config); let enabled = config.enabled; let \
      tools_visible_for_thread = !matches!( input.session_source, \
      SessionSource::SubAgent(SubAgentSource::Review) ); let tools_available_for_thread = \
      input.persistent_thread_state_available && tools_visible_for_thread; \
      input.thread_store.insert(config); let accounting_state = input .thread_store \
      .get_or_init::<GoalAccountingState>(GoalAccountingState::default); let Ok(thread_id) = \
      ThreadId::from_string(input.thread_store.level_id()) else { return; }; let \
      root_accounting_state = input .session_source .parent_thread_id() .or_else(|| { \
      ThreadId::from_string(input.session_store.level_id()) .ok() .filter(|_| \
      input.session_source.is_non_root_agent()) }) .and_then(|parent_thread_id| { self.goal_service \
      .runtime_for_thread(parent_thread_id) .or_else(|| { \
      ThreadId::from_string(input.session_store.level_id()) .ok() .and_then(|root_thread_id| { \
      self.goal_service.runtime_for_thread(root_thread_id) }) }) }) .map(|parent| { parent \
      .root_accounting_state() .unwrap_or_else(|| parent.accounting_state()) }); let runtime = \
      input.thread_store.get_or_init::<GoalRuntimeHandle>(|| { GoalRuntimeHandle::new( thread_id, \
      Arc::clone(&self.state_dbs), self.event_emitter.clone(), self.metrics.clone(), \
      self.thread_manager.clone(), accounting_state, GoalRuntimeConfig { analytics: \
      self.analytics.clone(), enabled, tools_available_for_thread, tools_visible_for_thread, \
      root_accounting_state, }, ) }); runtime.set_enabled(enabled); \
      self.goal_service.register_runtime(&runtime); }" };
  { source = "ext/goal/src/extension.rs"; line = 172; end_line = 183;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let Some(runtime) = goal_runtime_handle(input.thread_store) else { return; }; if \
      let Err(err) = runtime.restore_after_resume().await { tracing::warn!( \"failed to restore goal \
      runtime after thread resume for {}: {err}\", runtime.thread_id() ); } }" };
  { source = "ext/goal/src/extension.rs"; line = 187; end_line = 208;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let Some(runtime) = goal_runtime_handle(input.thread_store) else { return; }; let \
      accounting = runtime.accounting_state(); if let Some(turn_id) = \
      accounting.interrupted_turn_id() { if let Err(err) = runtime \
      .stop_active_goal_for_turn(&turn_id, ActiveGoalStopReason::EmptyResponse) .await { \
      tracing::warn!(\"failed to stop goal after interrupted empty turns: {err}\"); } \
      accounting.finish_turn(&turn_id); } if let Err(err) = runtime.continue_if_idle().await { \
      tracing::warn!( \"failed to continue active goal for idle thread {}: {err}\", \
      runtime.thread_id() ); } }" };
  { source = "ext/goal/src/extension.rs"; line = 212; end_line = 216;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { if let Some(runtime) = goal_runtime_handle(input.thread_store) { \
      self.goal_service.unregister_runtime(&runtime); } }" };
  { source = "ext/goal/src/extension.rs"; line = 245; end_line = 300;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let Some(runtime) = goal_runtime_handle(input.thread_store) else { return; }; if \
      !runtime.is_enabled() { return; } let Some(token_usage_at_turn_start) = \
      input.token_usage_at_turn_start else { tracing::warn!(\"skipping goal turn accounting: token \
      baseline unavailable\"); return; }; let accounting = runtime.accounting_state(); let \
      Ok(_turn_start_permit) = accounting.turn_start_permit().await else { return; }; if let Err(err) \
      = self .state_dbs .thread_goals() .clear_thread_goal_continuation_deferral(runtime.thread_id()) \
      .await { tracing::warn!(\"failed to clear deferred goal continuation: {err}\"); } \
      accounting.start_turn( input.turn_id, input.collaboration_mode.mode, token_usage_at_turn_start, \
      ); if matches!( input.collaboration_mode.mode, codex_protocol::config_types::ModeKind::Plan ) { \
      accounting.clear_current_turn_goal(); return; } let Ok(goal) = self .state_dbs .thread_goals() \
      .get_thread_goal(runtime.thread_id()) .await else { return; }; if let Some(goal) = goal && \
      matches!( goal.status, codex_state::ThreadGoalStatus::Active | \
      codex_state::ThreadGoalStatus::BudgetLimited ) { \
      accounting.mark_turn_goal_active(input.turn_id, goal.goal_id); } }" };
  { source = "ext/goal/src/extension.rs"; line = 309; end_line = 317;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { if let Some(runtime) = goal_runtime_handle(thread_store) && runtime.is_enabled() { \
      runtime .accounting_state() .record_item(turn_store.level_id(), item); } }" };
  { source = "ext/goal/src/extension.rs"; line = 321; end_line = 383;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let Some(runtime) = goal_runtime_handle(input.thread_store) else { return; }; if \
      !runtime.is_enabled() { return; } let turn_id = input.turn_store.level_id(); if let \
      Some(expected_goal_id) = runtime.accounting_state().execution_failure_goal(turn_id) && let \
      Err(err) = runtime .stop_active_goal_for_turn( turn_id, \
      ActiveGoalStopReason::ExecutionUnavailable { expected_goal_id }, ) .await { \
      input.thread_store.remove::<TurnStartOptions>(); tracing::warn!( \"failed to stop active goal \
      after repeated execution failures for {turn_id}: {err}\" ); return; } if let Err(err) = runtime \
      .stop_active_goal_for_turn(turn_id, ActiveGoalStopReason::EmptyResponse) .await { \
      input.thread_store.remove::<TurnStartOptions>(); tracing::warn!(\"failed to stop goal after \
      empty responses for {turn_id}: {err}\"); return; } if let Err(err) = runtime \
      .account_active_goal_progress( turn_id, &format!(\"{turn_id}:turn-stop\"), \
      codex_state::GoalAccountingMode::ActiveOnly, BudgetLimitedGoalDisposition::ClearActive, ) \
      .await { input.thread_store.remove::<TurnStartOptions>(); tracing::warn!( \"failed to account \
      active goal progress at turn stop for {turn_id}: {err}\" ); return; } let accounting = \
      runtime.accounting_state(); if accounting .current_active_goal_id_for_turn(turn_id) .is_some() \
      && let Some(options) = input.thread_store.get::<TurnStartOptions>() { \
      input.thread_store.insert_if( TurnStartOptions { parent_turn_id: Some(turn_id.to_string()), \
      ..options.as_ref().clone() }, |current| current.is_some(), ); } \
      accounting.finish_turn(turn_id); }" };
  { source = "ext/goal/src/extension.rs"; line = 387; end_line = 426;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let Some(runtime) = goal_runtime_handle(input.thread_store) else { return; }; if \
      !runtime.is_enabled() { runtime.accounting_state().reset_empty_responses(); return; } let \
      turn_id = input.turn_store.level_id(); input.thread_store.remove::<TurnStartOptions>(); if \
      input.reason != codex_protocol::protocol::TurnAbortReason::Interrupted { \
      runtime.accounting_state().reset_empty_responses(); } if let Err(err) = runtime \
      .account_active_goal_progress( turn_id, &format!(\"{turn_id}:turn-abort\"), \
      codex_state::GoalAccountingMode::ActiveOnly, BudgetLimitedGoalDisposition::ClearActive, ) \
      .await { tracing::warn!( \"failed to account active goal progress after turn abort for \
      {turn_id}: {err}\" ); return; } let accounting = runtime.accounting_state(); match input.reason \
      { codex_protocol::protocol::TurnAbortReason::Interrupted => { \
      accounting.interrupt_turn(turn_id); } codex_protocol::protocol::TurnAbortReason::Replaced | \
      codex_protocol::protocol::TurnAbortReason::ReviewEnded | \
      codex_protocol::protocol::TurnAbortReason::BudgetLimited => { accounting.finish_turn(turn_id); \
      } } }" };
  { source = "ext/goal/src/extension.rs"; line = 430; end_line = 453;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let Some(runtime) = goal_runtime_handle(input.thread_store) else { return; }; let \
      reason = if input.error.is_usage_limit() { ActiveGoalStopReason::UsageLimit } else { // The \
      turn has ended because the error was non-retryable or its\n// retries were exhausted. Block the \
      goal to prevent automatic\n// continuation from looping and consuming tokens, as can happen\n// \
      with compaction errors.\nActiveGoalStopReason::TurnError }; if let Err(err) = runtime \
      .stop_active_goal_for_turn(input.turn_id, reason) .await { tracing::warn!( error = \
      ?input.error, \"failed to stop active goal after turn error: {err}\" ); } }" };
  { source = "ext/goal/src/extension.rs"; line = 468; end_line = 482;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let Some(runtime) = goal_runtime_handle(thread_store) else { return; }; if \
      !runtime.is_enabled() { return; } if let Some(root_accounting_state) = \
      runtime.root_accounting_state() { \
      root_accounting_state.record_descendant_token_usage(&token_usage.last_token_usage); } let _ = \
      runtime .accounting_state() .record_token_usage(turn_store.level_id(), \
      &token_usage.total_token_usage); }" };
  { source = "ext/goal/src/extension.rs"; line = 491; end_line = 558;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let Some(runtime) = goal_runtime_handle(input.thread_store) else { return; }; if \
      !runtime.is_enabled() { return; } runtime.accounting_state().record_tool_outcome( \
      input.turn_id, input.tool_name, input.outcome, ); let goal_namespace = \
      input.tool_name.namespace.as_deref() == Some(GOALS_NAMESPACE); if goal_namespace && \
      input.tool_name.name == CREATE_GOAL_TOOL_NAME && matches!(input.outcome, \
      ToolCallOutcome::Completed { success: true }) { \
      input.thread_store.remove::<TurnStartOptions>(); if let Ok(_goal_state_permit) = \
      runtime.goal_state_permit().await && let Some(thread_manager) = self.thread_manager.upgrade() \
      && let Ok(thread) = thread_manager.get_thread(runtime.thread_id()).await && let \
      Some(root_turn_id) = thread.active_turn_root(input.turn_id).await { \
      input.thread_store.insert(TurnStartOptions { root_turn_id: Some(root_turn_id), parent_turn_id: \
      Some(input.turn_id.to_string()), ..Default::default() }); } } let \
      should_count_for_goal_progress = tool_attempt_counts_for_goal_progress(input.outcome) && \
      !(goal_namespace && input.tool_name.name == UPDATE_GOAL_TOOL_NAME); if \
      !should_count_for_goal_progress { return; } let turn_id = input.turn_id; let progress = match \
      runtime .account_active_goal_progress( turn_id, input.call_id, \
      codex_state::GoalAccountingMode::ActiveOnly, BudgetLimitedGoalDisposition::KeepActive, ) .await \
      { Ok(Some(progress)) => progress, Ok(None) => return, Err(err) => { tracing::warn!( \"failed to \
      account active goal progress after tool finish for {turn_id}: {err}\" ); return; } }; let goal \
      = progress.goal; if goal.status != ThreadGoalStatus::BudgetLimited { return; } if !runtime \
      .accounting_state() .mark_budget_limit_reported_if_new(progress.goal_id.as_str()) { return; } \
      let item = budget_limit_steering_item(&goal); runtime.inject_active_turn_steering(item).await; }" };
  { source = "ext/goal/src/tool.rs"; line = 180; end_line = 191;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { if !self.execution_allowed { return Err(FunctionCallError::RespondToModel( \"Goal \
      tools require a persistent thread.\".to_string(), )); } match &self.kind { GoalToolKind::Get => \
      self.handle_get(invocation).await, GoalToolKind::Create(runtime) => \
      self.handle_create(invocation, runtime).await, GoalToolKind::Update => \
      self.handle_update(invocation).await, } }" };
  { source = "file-system/src/environment_accessor.rs"; line = 132; end_line = 136;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let bytes = self.read_file(path, options).await?; String::from_utf8(bytes) \
      .map_err(|error| std::io::Error::new(std::io::ErrorKind::InvalidData, error)) }" };
  { source = "file-system/src/environment_accessor.rs"; line = 238; end_line = 238;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { file_system.watch_missing(missing, present).await }" };
  { source = "file-system/src/find_up.rs"; line = 104; end_line = 117;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { let marker_path = marker_path?; match file_system .get_metadata(&marker_path, \
      crate::GetMetadataOptions::default(), sandbox) .await { Ok(_) => Ok(Some(ancestor)), Err(err) \
      if err.kind() == io::ErrorKind::NotFound => Ok(None), Err(err) => match error_policy { \
      FindUpErrorPolicy::Propagate => Err(err), FindUpErrorPolicy::Ignore => Ok(None), }, } }" };
  { source = "file-system/src/lib.rs"; line = 681; end_line = 687;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let _ = (path, contents, sandbox); Err(io::Error::new( io::ErrorKind::Unsupported, \
      \"filesystem does not support streaming writes\", )) }" };
  { source = "file-system/src/lib.rs"; line = 697; end_line = 700;
    context = "call:Box::pin"; suffix = "close-paren";
    text =
      "async move { let bytes = self.read_file(path, options, sandbox).await?; \
      String::from_utf8(bytes).map_err(|err| io::Error::new(io::ErrorKind::InvalidData, err)) }" };
  { source = "file-system/src/metadata_batch.rs"; line = 35; end_line = 35;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { fs.get_metadata(&paths[index], options, sandbox).await }" };
  { source = "file-watcher/src/lib.rs"; line = 720; end_line = 739;
    context = "call:spawn"; suffix = "close-paren";
    text =
      "async move { loop { match raw_rx.recv().await { Some(Ok(event)) => { if \
      !is_mutating_event(&event) { continue; } if event.paths.is_empty() { continue; } let inner = \
      inner.as_ref().and_then(std::sync::Weak::upgrade); Self::notify_subscribers(&state, \
      inner.as_ref(), &event.paths).await; } Some(Err(err)) => { warn!(\"file watcher error: \
      {err}\"); } None => break, } } }" };
  { source = "git-utils/src/diff_tests.rs"; line = 91; end_line = 93;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { diff_against_sha(Path::new(\"git\"), &cwd, &GitSha::new(\"HEAD\")).await }" };
  { source = "git-utils/src/diff_tests.rs"; line = 276; end_line = 276;
    context = "call:tokio::spawn"; suffix = "comma";
    text =
      "async move { diff_against_sha(&git, &cwd, &GitSha::new(\"HEAD\")).await }" };
  { source = "git-utils/src/info.rs"; line = 727; end_line = 741;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { let file_owned = file; let args_vec: Vec<&str> = vec![ \"diff\", \
      \"--no-textconv\", \"--no-ext-diff\", \"--binary\", \"--no-index\", // -- ensures that \
      filenames that start with - are not treated as options.\n\"--\", null_device, &file_owned, ]; \
      run_git_command_with_timeout_from(git, &args_vec, cwd, fsmonitor).await }" };
  { source = "git-utils/src/info/remotes.rs"; line = 133; end_line = 154;
    context = "tail"; suffix = "close-brace";
    text =
      "async move { // A trailing empty URL clears the list on newer Git. Older Git\n// resolves its \
      first configured URL, including insteadOf rewrites.\nif last_empty && resets.await? { return \
      None; } // --get-url expands the configured fetch URL locally.\nlet output = \
      run_git_command_with_timeout(&[\"ls-remote\", \"--get-url\", \"--\", &name], cwd) .await?; if \
      !output.status.success() { return None; } let stdout = String::from_utf8(output.stdout).ok()?; \
      let mut lines = stdout.lines(); let url = lines.next()?; if lines.next().is_some() || \
      url.contains('\\r') || url.trim().is_empty() { return None; } let url = \
      SanitizedGitUrl::try_from(url.trim_start()).ok()?; Some((name, url)) }" };
  { source = "git-utils/src/info/remotes_tests.rs"; line = 181; end_line = 181;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { get_git_remote_urls_assume_git_repo(&spawned_repo).await }" };
  { source = "git-utils/src/status.rs"; line = 56; end_line = 77;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { let fsmonitor = detect_local_fsmonitor_override(&git, &cwd).await; // Submodule \
      worktree scans can execute filters selected by task-writable\n// Git configuration. Skip those \
      scans while retaining gitlink changes.\nlet output = run_git_command_with_timeout_from( &git, \
      &[ \"status\", \"--porcelain=v2\", \"--branch\", \"--no-ahead-behind\", \
      \"--ignore-submodules=dirty\", ], &cwd, fsmonitor, ) .await?; if !output.status.success() { \
      return None; } parse_worktree_status(&output.stdout) }" };
  { source = "git-utils/src/status.rs"; line = 92; end_line = 94;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { run_change_probe(&cwd, &probe_root).await }" };
  { source = "git-utils/src/status_tests.rs"; line = 254; end_line = 257;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { gate.await.ok()?; DIRTY_STATUS }" };
  { source = "git-utils/src/status_tests.rs"; line = 346; end_line = 350;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { scan_count.fetch_add(1, Ordering::Relaxed); \
      tokio::time::sleep(Duration::from_millis(25)).await; DIRTY_STATUS }" };
  { source = "git-utils/src/status_tests.rs"; line = 369; end_line = 373;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { first_scan_count.fetch_add(1, Ordering::Relaxed); \
      tokio::time::sleep(Duration::from_millis(25)).await; CLEAN_STATUS }" };
  { source = "git-utils/src/status_tests.rs"; line = 374; end_line = 378;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { second_scan_count.fetch_add(1, Ordering::Relaxed); \
      tokio::time::sleep(Duration::from_millis(25)).await; DIRTY_STATUS }" };
  { source = "git-utils/src/status_tests.rs"; line = 393; end_line = 396;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { first_scan_count.fetch_add(1, Ordering::Relaxed); DIRTY_STATUS }" };
  { source = "git-utils/src/status_tests.rs"; line = 403; end_line = 406;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { second_scan_count.fetch_add(1, Ordering::Relaxed); CLEAN_STATUS }" };
  { source = "git-utils/src/status_tests.rs"; line = 415; end_line = 418;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { third_scan_count.fetch_add(1, Ordering::Relaxed); DIRTY_STATUS }" };
  { source = "git-utils/src/status_tests.rs"; line = 440; end_line = 447;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { share_git_status_run(first_key, move || async move { first_scan_count.fetch_add(1, \
      Ordering::Relaxed); release_receiver.await.ok()?; DIRTY_STATUS }) .await }" };
  { source = "git-utils/src/status_tests.rs"; line = 441; end_line = 445;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { first_scan_count.fetch_add(1, Ordering::Relaxed); release_receiver.await.ok()?; \
      DIRTY_STATUS }" };
  { source = "git-utils/src/status_tests.rs"; line = 462; end_line = 465;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { second_scan_count.fetch_add(1, Ordering::Relaxed); CLEAN_STATUS }" };
  { source = "git-utils/src/status_tests.rs"; line = 482; end_line = 489;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { share_git_status_run(first_key, move || async move { first_scan_count.fetch_add(1, \
      Ordering::Relaxed); release_receiver.await.ok()?; DIRTY_STATUS }) .await }" };
  { source = "git-utils/src/status_tests.rs"; line = 483; end_line = 487;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { first_scan_count.fetch_add(1, Ordering::Relaxed); release_receiver.await.ok()?; \
      DIRTY_STATUS }" };
  { source = "git-utils/src/status_tests.rs"; line = 495; end_line = 501;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { share_git_status_run(second_key, move || async move { \
      second_scan_count.fetch_add(1, Ordering::Relaxed); CLEAN_STATUS }) .await }" };
  { source = "git-utils/src/status_tests.rs"; line = 496; end_line = 499;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { second_scan_count.fetch_add(1, Ordering::Relaxed); CLEAN_STATUS }" };
  { source = "git-utils/src/status_tests.rs"; line = 533; end_line = 539;
    context = "call:tokio::spawn"; suffix = "close-paren";
    text =
      "async move { share_git_status_run(first_key, move || async move { first_scan_count.fetch_add(1, \
      Ordering::Relaxed); std::future::pending().await }) .await }" };
  { source = "git-utils/src/status_tests.rs"; line = 534; end_line = 537;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { first_scan_count.fetch_add(1, Ordering::Relaxed); std::future::pending().await }" };
  { source = "git-utils/src/status_tests.rs"; line = 552; end_line = 555;
    context = "closure"; suffix = "close-paren";
    text =
      "async move { second_scan_count.fetch_add(1, Ordering::Relaxed); CLEAN_STATUS }" };
]
