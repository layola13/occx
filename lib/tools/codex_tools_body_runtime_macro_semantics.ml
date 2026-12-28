(* Completeness deepening round 33 (2026-12-25, tools
   line): body-level runtime macros -- tracing
   observability + async coordination (553 occurrences
   over the 18 owning crates; see
   codex_body_runtime_macro_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   remaining crates' share: 125 occurrences (warn 29,
   debug 8, info 2, info_span 6, select 36, join 13,
   try_join 2, pin 20, pin_mut 3, poll 6; test-file
   39; code-mode-host 30, code-mode-runtime 29,
   ext/goal 23, code-mode 20, git-utils 16,
   file-watcher 5, tools 1, file-search 1) semantic
   1:1, each occurrence a record of source, line,
   macro path and invocation text verbatim with
   whitespace outside string literals collapsed, in
   source order; nested invocations are separate
   occurrences.  ococ overlap: none (OCaml has no
   Rust tracing/tokio macro surface); registered
   only, no replacement. *)

open Codex_body_runtime_macro_semantics

let bodied_occurrences = 125

let all_occurrences : runtime_macro list = [
  { source = "code-mode-host/src/grpc/delegate.rs"; line = 63; path = "tokio::select"; text = "tokio::select! { biased; result = receiver => result .map_err(|_| \
      \"code-mode client closed before returning tool output\".to_string())?, _ = cancellation.cancelled() \
      => { Err(\"code mode delegate request cancelled\".to_string()) } _ = session.closed.cancelled() => \
      { Err(\"code-mode session closed before returning tool output\".to_string()) } }" };
  { source = "code-mode-host/src/grpc/events.rs"; line = 43; path = "tokio::select"; text = "tokio::select! { _ = writer_closed.cancelled() => return, event = \
      receiver.recv() => match event { Some(event) => event, None => return, }, }" };
  { source = "code-mode-host/src/grpc/events.rs"; line = 55; path = "tokio::select"; text = "tokio::select! { _ = writer_closed.cancelled() => return, result \
      = output.send(Ok(message)) => { if result.is_err() { writer_closed.cancel(); return; } } }" };
  { source = "code-mode-host/src/grpc/events.rs"; line = 88; path = "tokio::select"; text = "tokio::select! { biased; _ = self.closed.cancelled() => { return \
      Err(\"code-mode session event stream is closed\".to_string()); } _ = cancellation.cancelled() => { \
      return Err(\"code-mode session event was cancelled\".to_string()); } permit = Arc::clone(&self.permits).acquire_owned() \
      => permit .map_err(|_| \"code-mode session event queue is closed\".to_string())?, }" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 238; path = "tokio::select"; text = "tokio::select! { _ = session.closed.cancelled() => { return Err(Status::cancelled(\"code-mode \
      session is closed\")); } result = session.runtime.execute_with_catalog(request, catalog_revision, Arc::new(delegate::GrpcDelegate::new(Arc::downgrade(&session))), \
      Some(yield_signal)) => { result.map_err(Status::failed_precondition)? } }" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 269; path = "tokio::select"; text = "tokio::select! { biased; _ = sender.closed() => {} response = started.initial_response() \
      => { // Freeze timing before conversion or transport backpressure. let code_mode_host_duration = received_at.elapsed(); \
      let event = response.and_then(|response| { let response = response.with_code_mode_host_duration(code_mode_host_duration); \
      let outcome = conversions::execution_outcome(response) .map_err(|error| error.to_string())?; Ok(proto::ExecuteEvent \
      { event: Some(proto::execute_event::Event::Outcome(outcome)), }) }).map_err(Status::internal); let \
      _ = sender.send(event).await; } _ = session.closed.cancelled() => {} }" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 334; path = "tokio::select"; text = "tokio::select! { biased; _ = registration.cancellation().cancelled() \
      => { return Err(Status::cancelled(\"code-mode wait was cancelled\")); } _ = session.closed.cancelled() \
      => { return Err(Status::cancelled(\"code-mode session is closed\")); } outcome = session.runtime.wait(request, \
      Some(registration.yield_signal())) => { outcome.map_err(Status::failed_precondition)? } }" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 440; path = "tracing::info_span"; text = "tracing::info_span!(\"code_mode_host.grpc.open_session\")" };
  { source = "code-mode-host/src/grpc/mod.rs"; line = 504; path = "tracing::info_span"; text = "tracing::info_span!( \"code_mode_host.grpc.execute\", otel.name = \
      \"code_mode_host.grpc.execute\", session.id = %request.session_id, execution.id = %request.execution_id, \
      call_id = %request.tool_call_id, )" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 268; path = "tokio::pin"; text = "tokio::pin!(termination)" };
  { source = "code-mode-host/src/grpc/robustness_tests.rs"; line = 474; path = "tokio::pin"; text = "tokio::pin!(dispatch)" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 56; path = "tokio::select"; text = "tokio::select! { _ = sender.closed() => {} _ = closed.cancelled() \
      => return, }" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 165; path = "tokio::select"; text = "tokio::select! { biased; _ = cancellation.cancelled() => { return \
      Err(\"code mode delegate request cancelled\".to_string()); } _ = self.closed.cancelled() => { return \
      Err(\"code-mode session closed before dispatching its tool call\".to_string()); } reservation = reservations.next() \
      => match reservation { Some(Ok(reservation)) => reservation, Some(Err(_)) => continue, None => { return \
      Err(\"matching code-mode tool subscriptions are unavailable\".to_string()); } }, }" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 154; path = "tokio::select"; text = "tokio::select! { _ = events.closed() => {} _ = session.closed.cancelled() \
      => {} }" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 241; path = "tracing::warn"; text = "tracing::warn!(session_id = %session.id, \"code-mode host session \
      failed: {reason}\")" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 283; path = "tokio::select"; text = "tokio::select! { biased; _ = self.closed.cancelled() => { Err(Status::cancelled(\"code-mode \
      session is closed\")) } result = self.runtime.terminate(request) => { result.map_err(Status::failed_precondition) \
      } }" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 393; path = "tokio::select"; text = "tokio::select! { _ = self.closed.cancelled() => { return Err(\"code-mode \
      session closed before cell admission\".to_string()); } _ = cancellation.cancelled() => { return Err(\"code-mode \
      callback was cancelled before cell admission\".to_string()); } _ = changed => {} }" };
  { source = "code-mode-host/src/grpc_stdio.rs"; line = 39; path = "tokio::select"; text = "tokio::select! { result = server => result.context(\"code-mode gRPC \
      stdio connection failed\"), _ = closed.cancelled() => Ok(()), }" };
  { source = "code-mode-host/src/grpc_transport.rs"; line = 32; path = "info"; text = "info!(\"codex-code-mode-host listening on http://{local_address}\")" };
  { source = "code-mode-host/src/main.rs"; line = 66; path = "tracing::info"; text = "tracing::info!(\"codex-code-mode-host OTEL trace websocket listening \
      on ws://{listen_addr}\")" };
  { source = "code-mode-host/src/main.rs"; line = 68; path = "tracing::info_span"; text = "tracing::info_span!( \"code_mode_host.startup\", otel.name = \"code_mode_host.startup\" \
      )" };
  { source = "code-mode-host/src/main.rs"; line = 76; path = "tokio::select"; text = "tokio::select! { result = main_transport => result, result = trace_transport.wait_for_failure() \
      => result, }" };
  { source = "code-mode-host/src/main.rs"; line = 85; path = "tracing::warn"; text = "tracing::warn!(%error, \"failed to finish code-mode host telemetry \
      shutdown\")" };
  { source = "code-mode-host/tests/capacity.rs"; line = 44; path = "tokio::select"; text = "tokio::select! { permit = self.release.acquire() => { permit.map_err(|error| \
      error.to_string())?.forget(); Ok(CodeModeToolResult::from(json!(\"done\"))) } _ = cancellation.cancelled() \
      => Err(\"cancelled\".to_string()), }" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1098; path = "tokio::join"; text = "tokio::join!(slow_response, fast_response)" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1306; path = "tokio::try_join"; text = "tokio::try_join!(lease.message(), subscription.message())" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1463; path = "tokio::join"; text = "tokio::join!(first, concurrent)" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1484; path = "tokio::join"; text = "tokio::join!( execute(&session, callback, delegate.clone()), execute(&session, \
      request(r#\"text(\"concurrent\")\"#), delegate.clone()), )" };
  { source = "code-mode-host/tests/grpc_notifications.rs"; line = 75; path = "tokio::select"; text = "tokio::select! { _ = cancellation.cancelled() => { self.cancelled.add_permits(/*n*/ \
      1); Err(\"notification cancelled\".to_string()) } permit = self.release.acquire() => { permit .map_err(|_| \
      \"notification release closed\".to_string())? .forget(); self.delivered.add_permits(/*n*/ 1); Ok(()) \
      } }" };
  { source = "code-mode-host/tests/settled.rs"; line = 44; path = "tokio::select"; text = "tokio::select! { _ = self.release.notified() => Ok(CodeModeToolResult::from(json!(\"slow\"))), \
      _ = cancellation.cancelled() => Err(\"cancelled\".to_string()), }" };
  { source = "code-mode-runtime/src/cell_actor/callbacks.rs"; line = 35; path = "warn"; text = "warn!(\"failed to deliver code mode notification: {err}\")" };
  { source = "code-mode-runtime/src/cell_actor/callbacks.rs"; line = 110; path = "warn"; text = "warn!(\"{failure_reason}\")" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 145; path = "tokio::select"; text = "tokio::select! { biased; _ = cancellation_token.cancelled(), if !termination \
      => { termination = true; yield_timer = None; yield_signal = None; drop(command_rx.take()); begin_termination( \
      &runtime_tx, &runtime_control_tx, &runtime_terminate_handle, &cancellation_token, ); if runtime_closed \
      { finish_callbacks( &callback_cancellation_token, &mut notification_tasks, &mut tool_tasks, CallbackCompletion::Cancel, \
      task_failure_handler.as_ref(), ).await; finish_termination( &cell_state, observer.take().map(|observer| \
      observer.response_tx), CellEvent::Terminated { content_items: output.take(), }, ); break; } } maybe_command \
      = async { match command_rx.as_mut() { Some(command_rx) => command_rx.recv().await, None => std::future::pending::<Option<CellCommand>>().await, \
      } } => { let Some(CellCommand::Observe { observation, response_tx }) = maybe_command else { cancellation_token.cancel(); \
      continue; }; let mode = observation.mode; if response_tx.is_closed() { continue; } let response_tx \
      = match cell_state.route_observation(response_tx) { ObservationDelivery::Running(response_tx) => response_tx, \
      ObservationDelivery::Delivered => break, ObservationDelivery::Buffered | ObservationDelivery::Closed \
      => continue, }; if observer .as_ref() .is_some_and(|observer| observer.response_tx.is_closed()) { observer \
      = None; yield_timer = None; yield_signal = None; } if observer.is_some() || termination { let _ = response_tx.send(Err(CellError::Busy)); \
      continue; } if matches!(mode, ObserveMode::PendingFrontier) && pending_frontier_ready { pending_frontier_ready \
      = !send_pending(&mut output, response_tx, &mut pending_tool_call_ids); continue; } yield_signal = Some(observation.yield_signal.clone()); \
      observer = Some(Observer { observation, response_tx }); yield_timer = observer.as_ref().and_then(observer_timer); \
      if runtime_paused && matches!(mode, ObserveMode::YieldAfter(_)) { pending_frontier_ready = false; pending_tool_call_ids.clear(); \
      } resume_for_observation( mode, &mut runtime_paused, &runtime_tx, &runtime_control_tx, ); } _ = async \
      { tokio::select! { _ = async { if let Some(yield_timer) = yield_timer.as_mut() { yield_timer.await; \
      } else { std::future::pending::<()>().await; } } => {} _ = async { if let Some(yield_signal) = yield_signal.as_ref() \
      { yield_signal.cancelled().await; } else { std::future::pending::<()>().await; } } => {} } } => { yield_timer \
      = None; yield_signal = None; if let Some(observer) = observer.take() { send_yield(&mut output, observer.response_tx); \
      } } maybe_event = async { if runtime_closed { std::future::pending().await } else { event_rx.recv().await \
      } }, if !yield_deadline_elapsed => { let Some(event) = maybe_event else { runtime_closed = true; yield_timer \
      = None; yield_signal = None; if termination || cancellation_token.is_cancelled() { finish_callbacks( \
      &callback_cancellation_token, &mut notification_tasks, &mut tool_tasks, CallbackCompletion::Cancel, \
      task_failure_handler.as_ref(), ).await; finish_termination( &cell_state, observer.take().map(|observer| \
      observer.response_tx), CellEvent::Terminated { content_items: output.take(), }, ); break; } if !runtime_failure_reported \
      && let Some(task_failure_handler) = &task_failure_handler { runtime_failure_reported = true; task_failure_handler( \
      \"code-mode V8 runtime thread ended unexpectedly\".to_string(), ); } finish_callbacks( &callback_cancellation_token, \
      &mut notification_tasks, &mut tool_tasks, CallbackCompletion::DrainNotifications, task_failure_handler.as_ref(), \
      ) .await; host .commit_completion( HashMap::new(), || { take_completed_event(&mut output, Some( \"exec \
      runtime ended unexpectedly\".to_string(), )) }, Arc::clone(&cell_state), ) .await; match cell_state.deliver_completion( \
      observer.take().map(|observer| observer.response_tx), ) { CompletionDelivery::Delivered => break, CompletionDelivery::Buffered \
      => {} CompletionDelivery::Rejected(response_tx) => { finish_termination( &cell_state, response_tx, \
      CellEvent::Terminated { content_items: output.take(), }, ); break; } } continue; }; match event { // \
      Keep the observer attached until termination has drained the output. RuntimeEvent::Started | RuntimeEvent::Pending \
      | RuntimeEvent::YieldRequested if termination => {} RuntimeEvent::Started => { yield_timer = observer.as_ref().and_then(observer_timer); \
      } RuntimeEvent::Pending => { runtime_paused = true; if let Some(observer) = observer.take_if(|observer| \
      { matches!(observer.observation.mode, ObserveMode::PendingFrontier) }) { yield_timer = None; yield_signal \
      = None; pending_frontier_ready = !send_pending(&mut output, observer.response_tx, &mut pending_tool_call_ids); \
      } else { pending_tool_call_ids.clear(); let _ = runtime_control_tx.send(RuntimeControlCommand::Continue); \
      runtime_paused = false; } } RuntimeEvent::ContentItem(item) => { output.push(item); } RuntimeEvent::YieldRequested \
      => { if let Some(observer) = observer.take_if(|observer| { matches!(observer.observation.mode, ObserveMode::YieldAfter(_)) \
      }) { yield_timer = None; yield_signal = None; send_yield(&mut output, observer.response_tx); } } RuntimeEvent::Notify \
      { call_id, text } => { spawn_notification( &mut notification_tasks, Arc::clone(&host), call_id, text, \
      callback_cancellation_token.child_token(), task_failure_handler.clone(), ); } RuntimeEvent::ToolCall \
      { id, name, kind, input } => { pending_tool_call_ids.push(id.clone()); spawn_tool( &mut tool_tasks, \
      Arc::clone(&host), CellToolCall { id, name: CellToolName { name: name.name, namespace: name.namespace, \
      }, kind: cell_tool_kind(kind), input, }, runtime_tx.clone(), callback_cancellation_token.child_token(), \
      task_failure_handler.clone(), ); } RuntimeEvent::Result { stored_value_writes, error_text } => { runtime_closed \
      = true; yield_timer = None; yield_signal = None; if termination || cancellation_token.is_cancelled() \
      { finish_callbacks( &callback_cancellation_token, &mut notification_tasks, &mut tool_tasks, CallbackCompletion::Cancel, \
      task_failure_handler.as_ref(), ).await; finish_termination( &cell_state, observer.take().map(|observer| \
      observer.response_tx), CellEvent::Terminated { content_items: output.take(), }, ); break; } finish_callbacks( \
      &callback_cancellation_token, &mut notification_tasks, &mut tool_tasks, CallbackCompletion::DrainNotifications, \
      task_failure_handler.as_ref(), ) .await; host .commit_completion( stored_value_writes, || take_completed_event(&mut \
      output, error_text), Arc::clone(&cell_state), ) .await; match cell_state.deliver_completion( observer.take().map(|observer| \
      observer.response_tx), ) { CompletionDelivery::Delivered => break, CompletionDelivery::Buffered => \
      {} CompletionDelivery::Rejected(response_tx) => { finish_termination( &cell_state, response_tx, CellEvent::Terminated \
      { content_items: output.take(), }, ); break; } } } RuntimeEvent::ThreadPanicked => { runtime_failure_reported \
      = true; } } } task_result = notification_tasks.join_next(), if !notification_tasks.is_empty() => { \
      report_task_result( task_result, \"notification\", task_failure_handler.as_ref(), ); } task_result \
      = tool_tasks.join_next(), if !tool_tasks.is_empty() => { report_task_result(task_result, \"tool\", \
      task_failure_handler.as_ref()); } }" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 227; path = "tokio::select"; text = "tokio::select! { _ = async { if let Some(yield_timer) = yield_timer.as_mut() \
      { yield_timer.await; } else { std::future::pending::<()>().await; } } => {} _ = async { if let Some(yield_signal) \
      = yield_signal.as_ref() { yield_signal.cancelled().await; } else { std::future::pending::<()>().await; \
      } } => {} }" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 201; path = "std::pin::pin"; text = "std::pin::pin!(tx.send(RuntimeEvent::ContentItem(OutputItem::InputText \
      { text: \"blocked\".to_string(), })))" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 204; path = "futures::poll"; text = "futures::poll!(send.as_mut())" };
  { source = "code-mode-runtime/src/runtime/callbacks_tests.rs"; line = 146; path = "std::pin::pin"; text = "std::pin::pin!(v8::TryCatch::new(scope))" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 31; path = "std::pin::pin"; text = "std::pin::pin!(raw.reserve())" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 32; path = "futures::poll"; text = "futures::poll!(next.as_mut())" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 34; path = "tokio::select"; text = "tokio::select! { result = &mut done_rx => break result.unwrap(), \
      permit = &mut next => slot = permit.unwrap(), }" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 100; path = "std::pin::pin"; text = "std::pin::pin!(tx.send(RuntimeEvent::YieldRequested))" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 101; path = "futures::poll"; text = "futures::poll!(send.as_mut())" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 101; path = "std::pin::pin"; text = "std::pin::pin!(v8::TryCatch::new(scope))" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 12; path = "std::pin::pin"; text = "std::pin::pin!(v8::TryCatch::new(scope))" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 65; path = "std::pin::pin"; text = "std::pin::pin!(v8::TryCatch::new(scope))" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 90; path = "std::pin::pin"; text = "std::pin::pin!(v8::TryCatch::new(scope))" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 37; path = "std::pin::pin"; text = "std::pin::pin!(v8::TryCatch::new(scope))" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 276; path = "std::pin::pin"; text = "std::pin::pin!(v8::TryCatch::new(scope))" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 120; path = "tokio::select"; text = "tokio::select! { _ = self.tool_release.notified() => { self.tool_finished.store(true, \
      Ordering::Release); Ok(CodeModeToolResult::from(serde_json::Value::Null)) } _ = cancellation_token.cancelled() \
      => { self.tool_finished.store(true, Ordering::Release); let _ = self.events_tx.send(DelegateEvent::ToolCancelled); \
      Err(\"cancelled\".to_string()) } }" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 419; path = "tokio::join"; text = "tokio::join!( wait_until_tool_started(&delegate), started.initial_response(), \
      )" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 450; path = "tokio::join"; text = "tokio::join!( wait_until_tool_started(&delegate), service.terminate(cell_id(\"1\").into()), \
      )" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 476; path = "tokio::select"; text = "tokio::select! { biased; _ = delegate.tool_started.notified() => \
      Ok(()), _ = delegate.cell_closed.cancelled() => Err(\"cell closed before nested tool started\"), }" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 504; path = "tokio::select"; text = "tokio::select! { _ = self.tool_release.notified() => Ok(CodeModeToolResult::from(JsonValue::Null)), \
      _ = cancellation_token.cancelled() => Err(\"cancelled\".to_string()), }" };
  { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 294; path = "tokio::select"; text = "tokio::select! { biased; _ = cancellation_token.cancelled() => { \
      return CompletionCommit::Rejected; } stored_values = self.inner.stored_values.lock() => stored_values, \
      }" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 118; path = "tokio::pin"; text = "tokio::pin!(commit)" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 215; path = "tokio::pin"; text = "tokio::pin!(execution)" };
  { source = "code-mode-runtime/src/session_runtime/tests.rs"; line = 226; path = "tokio::pin"; text = "tokio::pin!(shutdown)" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 121; path = "std::pin::pin"; text = "std::pin::pin!(v8::TryCatch::new(scope))" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 184; path = "std::pin::pin"; text = "std::pin::pin!(v8::TryCatch::new(scope))" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 46; path = "tokio::select"; text = "tokio::select! { biased; _ = inner.stopped.cancelled() => return, \
      message = stream.message() => message, }" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 191; path = "tokio::select"; text = "tokio::select! { biased; _ = cancellation.cancelled() => return, \
      result = callback => match result { Ok(result) => result, Err(_) => Err(\"code-mode tool delegate panicked\".to_string()), \
      }, }" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 213; path = "tokio::select"; text = "tokio::select! { biased; _ = cancellation.cancelled() => {} // NotFound \
      can mean an invocation in a live session was canceled. // Check cancellation before treating a completion \
      error as fatal. result = async { let _permit = self.completion_permits.acquire().await .map_err(|_| \
      \"code-mode completion queue is closed\".to_string())?; let mut client = self.client()?; deadline::request( \
      self, \"tool invocation completion\", Duration::ZERO, client.complete_tool_call(self.request(request)), \
      ).await } => { if let Err(error) = result && !cancellation.is_cancelled() && !self.stopped.is_cancelled() \
      { self.fail(error); } } }" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 258; path = "warn"; text = "warn!(\"code-mode notification was dropped: {error}\")" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 302; path = "tokio::select"; text = "tokio::select! { biased; _ = self.stopped.cancelled() => return, \
      result = callback => result, }" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 309; path = "warn"; text = "warn!(\"code-mode notification delegate failed: {error}\")" };
  { source = "code-mode/src/grpc_session/callbacks.rs"; line = 310; path = "warn"; text = "warn!(\"code-mode notification delegate panicked\")" };
  { source = "code-mode/src/grpc_session/callbacks_tests.rs"; line = 112; path = "tokio::pin"; text = "tokio::pin!(completion)" };
  { source = "code-mode/src/grpc_session/callbacks_tests.rs"; line = 113; path = "futures::poll"; text = "futures::poll!(completion.as_mut())" };
  { source = "code-mode/src/grpc_session/deadline.rs"; line = 57; path = "tokio::select"; text = "tokio::select! { biased; _ = session.stopped.cancelled() => { return \
      Err(\"gRPC code-mode session closed\".to_string()); } result = enforce(operation, runtime_timeout, \
      request) => result, }" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 196; path = "tracing::info_span"; text = "tracing::info_span!(\"code_mode.grpc.open_session\")" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 245; path = "tracing::warn"; text = "tracing::warn!(%error, retry = retries + 1, \"retrying code-mode \
      session admission\")" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 314; path = "tracing::info_span"; text = "tracing::info_span!( \"code_mode.grpc.subscribe_to_tool_calls\", \
      session.id = %inner.id, )" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 67; path = "debug"; text = "debug!(\"abandoned code-mode execution termination raced closure: \
      {error}\")" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 90; path = "tracing::info_span"; text = "tracing::info_span!( \"code_mode.grpc.execute\", otel.name = \"code_mode.grpc.execute\", \
      execution.id = %execution_id, call_id = %request.tool_call_id, )" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 261; path = "tokio::select"; text = "tokio::select! { biased; _ = response_tx.closed() => return, outcome \
      = deadline::session_request( &self, \"execution outcome\", runtime_timeout, stream.message(), ) => \
      match outcome { Ok(Some(grpc::ExecuteEvent { event: Some(grpc::execute_event::Event::Outcome(outcome)), \
      })) => conversion::runtime_response(outcome), Ok(Some(_)) => { Err(\"gRPC code-mode execution returned \
      an unexpected event\".to_string()) } Ok(None) => Err(\"gRPC code-mode execution omitted its initial \
      outcome\".to_string()), Err(error) => Err(error), }, }" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 290; path = "tokio::select"; text = "tokio::select! { biased; _ = response_tx.closed() => return, _ = \
      self.settle_notifications(&response) => {} }" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 403; path = "debug"; text = "debug!(\"could not yield code-mode observation early: {error}\")" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 177; path = "tokio::select"; text = "tokio::select! { biased; _ = self.shutdown_requested.cancelled() \
      => { return Err(SHUTDOWN_ERROR.into()); } permit = self.opening_permit.acquire() => permit .map_err(|_| \
      \"gRPC code-mode session opening coordinator closed\".to_string())?, }" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 200; path = "tokio::select"; text = "tokio::select! { biased; _ = self.shutdown_requested.cancelled() \
      => { return Err(SHUTDOWN_ERROR.into()); } session = self.provider.open_binding(&self.options, self.output_truncation.get().copied()) \
      => session?, }" };
  { source = "ext/goal/src/api.rs"; line = 82; path = "tracing::warn"; text = "tracing::warn!(\"failed to apply external goal status runtime effects: \
      {err}\")" };
  { source = "ext/goal/src/api.rs"; line = 195; path = "tracing::warn"; text = "tracing::warn!(\"failed to prepare external goal mutation: {err}\")" };
  { source = "ext/goal/src/api.rs"; line = 318; path = "tracing::warn"; text = "tracing::warn!(\"failed to prepare external goal mutation: {err}\")" };
  { source = "ext/goal/src/api.rs"; line = 341; path = "tracing::warn"; text = "tracing::warn!(\"failed to apply external goal clear runtime effects: \
      {err}\")" };
  { source = "ext/goal/src/extension.rs"; line = 178; path = "tracing::warn"; text = "tracing::warn!( \"failed to restore goal runtime after thread resume \
      for {}: {err}\", runtime.thread_id() )" };
  { source = "ext/goal/src/extension.rs"; line = 198; path = "tracing::warn"; text = "tracing::warn!(\"failed to stop goal after interrupted empty turns: \
      {err}\")" };
  { source = "ext/goal/src/extension.rs"; line = 203; path = "tracing::warn"; text = "tracing::warn!( \"failed to continue active goal for idle thread \
      {}: {err}\", runtime.thread_id() )" };
  { source = "ext/goal/src/extension.rs"; line = 254; path = "tracing::warn"; text = "tracing::warn!(\"skipping goal turn accounting: token baseline unavailable\")" };
  { source = "ext/goal/src/extension.rs"; line = 268; path = "tracing::warn"; text = "tracing::warn!(\"failed to clear deferred goal continuation: {err}\")" };
  { source = "ext/goal/src/extension.rs"; line = 340; path = "tracing::warn"; text = "tracing::warn!( \"failed to stop active goal after repeated execution \
      failures for {turn_id}: {err}\" )" };
  { source = "ext/goal/src/extension.rs"; line = 350; path = "tracing::warn"; text = "tracing::warn!(\"failed to stop goal after empty responses for {turn_id}: \
      {err}\")" };
  { source = "ext/goal/src/extension.rs"; line = 363; path = "tracing::warn"; text = "tracing::warn!( \"failed to account active goal progress at turn \
      stop for {turn_id}: {err}\" )" };
  { source = "ext/goal/src/extension.rs"; line = 410; path = "tracing::warn"; text = "tracing::warn!( \"failed to account active goal progress after turn \
      abort for {turn_id}: {err}\" )" };
  { source = "ext/goal/src/extension.rs"; line = 448; path = "tracing::warn"; text = "tracing::warn!( error = ?input.error, \"failed to stop active goal \
      after turn error: {err}\" )" };
  { source = "ext/goal/src/extension.rs"; line = 540; path = "tracing::warn"; text = "tracing::warn!( \"failed to account active goal progress after tool \
      finish for {turn_id}: {err}\" )" };
  { source = "ext/goal/src/runtime.rs"; line = 464; path = "tracing::debug"; text = "tracing::debug!(\"skipping goal continuation because live thread \
      is unavailable\")" };
  { source = "ext/goal/src/runtime.rs"; line = 506; path = "tracing::debug"; text = "tracing::debug!( ?reason, \"skipping goal continuation because automatic \
      idle work was rejected\" )" };
  { source = "ext/goal/src/runtime.rs"; line = 512; path = "tracing::debug"; text = "tracing::debug!( %error, \"skipping goal continuation because turn \
      input submission failed\" )" };
  { source = "ext/goal/src/runtime.rs"; line = 540; path = "tracing::debug"; text = "tracing::debug!(\"skipping goal steering because thread manager is \
      unavailable\")" };
  { source = "ext/goal/src/runtime.rs"; line = 544; path = "tracing::debug"; text = "tracing::debug!(\"skipping goal steering because live thread is unavailable\")" };
  { source = "ext/goal/src/runtime.rs"; line = 548; path = "tracing::debug"; text = "tracing::debug!(\"skipping goal steering because no turn is active\")" };
  { source = "ext/goal/src/tool.rs"; line = 510; path = "tracing::warn"; text = "tracing::warn!( \"failed to set empty thread preview from goal objective \
      for {thread_id}: {err}\" )" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 425; path = "tokio::join"; text = "tokio::join!( harness.notify_tool_finish(\"turn-1\", \"call-shell-1\", \
      \"shell\"), harness.notify_tool_finish(\"turn-1\", \"call-shell-2\", \"shell\"), )" };
  { source = "file-search/src/lib.rs"; line = 557; path = "select"; text = "select! { recv(work_rx) -> signal => { let Ok(signal) = signal else \
      { break; }; match signal { WorkSignal::QueryUpdated(query) => { ranking = None; let append = query.starts_with(&last_query); \
      nucleo.pattern.reparse( 0, &query, CaseMatching::Ignore, Normalization::Smart, append, ); last_query \
      = query; will_notify = true; next_notify = after(Duration::from_millis(0)); } WorkSignal::NucleoNotify \
      => { if !will_notify { will_notify = true; next_notify = after(Duration::from_millis(TICK_TIMEOUT_MS)); \
      } } WorkSignal::WalkComplete => { walk_complete = true; if !will_notify { will_notify = true; next_notify \
      = after(Duration::from_millis(0)); } } WorkSignal::Shutdown => { break; } } } recv(next_notify) -> \
      _ => { will_notify = false; if ranking.is_none() { let status = nucleo.tick(TICK_TIMEOUT_MS); if status.changed \
      { ranking = snapshot::Ranking::start(&nucleo, &last_query, walk_complete); } if ranking.is_none() && \
      !status.running && walk_complete { inner.reporter.on_complete(); } } if let Some(active) = &mut ranking \
      { if let Some(snapshot) = active.advance( &inner, &nucleo, &last_query, &mut matcher, Duration::from_millis(TICK_TIMEOUT_MS), \
      ) { inner.reporter.on_update(&snapshot); ranking = None; } // Resume this snapshot or collect work \
      that arrived while ranking it. will_notify = true; next_notify = after(Duration::ZERO); } } default(Duration::from_millis(100)) \
      => { // Occasionally check the cancel flag. } }" };
  { source = "file-watcher/src/lib.rs"; line = 305; path = "tokio::select"; text = "tokio::select! { event = self.rx.recv() => match event { Some(event) \
      => self.changed_paths.extend(event.paths), None => break, }, _ = sleep_until(deadline) => break, }" };
  { source = "file-watcher/src/lib.rs"; line = 662; path = "warn"; text = "warn!(\"failed to unwatch {}: {err}\", path.display())" };
  { source = "file-watcher/src/lib.rs"; line = 675; path = "warn"; text = "warn!(\"failed to watch {}: {err}\", path.display())" };
  { source = "file-watcher/src/lib.rs"; line = 734; path = "warn"; text = "warn!(\"file watcher error: {err}\")" };
  { source = "file-watcher/src/lib.rs"; line = 741; path = "warn"; text = "warn!(\"file watcher loop skipped: no Tokio runtime available\")" };
  { source = "git-utils/src/baseline_recovery_tests.rs"; line = 67; path = "tokio::pin"; text = "tokio::pin!(reset, ensure, diff)" };
  { source = "git-utils/src/baseline_recovery_tests.rs"; line = 69; path = "tokio::select"; text = "tokio::select! { _ = &mut reset => Some(\"reset\"), _ = &mut ensure \
      => Some(\"ensure\"), _ = &mut diff => Some(\"diff\"), () = tokio::time::sleep(Duration::from_millis(500)) \
      => None, }" };
  { source = "git-utils/src/baseline_recovery_tests.rs"; line = 80; path = "tokio::try_join"; text = "tokio::try_join!(reset, ensure, diff)" };
  { source = "git-utils/src/info.rs"; line = 87; path = "tokio::join"; text = "tokio::join!( run_git_command_with_timeout( &[\"rev-parse\", \"--revs-only\", \
      \"HEAD\", \"--abbrev-ref\", \"HEAD\"], cwd ), get_git_origin_url(cwd) )" };
  { source = "git-utils/src/info.rs"; line = 744; path = "futures::pin_mut"; text = "futures::pin_mut!(results)" };
  { source = "git-utils/src/info/remotes.rs"; line = 159; path = "std::pin::pin"; text = "std::pin::pin!(resolved)" };
  { source = "git-utils/src/status_tests.rs"; line = 167; path = "tokio::join"; text = "tokio::join!( get_worktree_status_in_repo(&first_directory, repository.path()), \
      get_has_changes_in_repo(&second_directory, repository.path()), )" };
  { source = "git-utils/src/status_tests.rs"; line = 258; path = "futures::pin_mut"; text = "futures::pin_mut!(first)" };
  { source = "git-utils/src/status_tests.rs"; line = 259; path = "futures::poll"; text = "futures::poll!(&mut first)" };
  { source = "git-utils/src/status_tests.rs"; line = 264; path = "futures::pin_mut"; text = "futures::pin_mut!(second)" };
  { source = "git-utils/src/status_tests.rs"; line = 265; path = "futures::poll"; text = "futures::poll!(&mut second)" };
  { source = "git-utils/src/status_tests.rs"; line = 267; path = "tokio::join"; text = "tokio::join!(first, second)" };
  { source = "git-utils/src/status_tests.rs"; line = 276; path = "tokio::join"; text = "tokio::join!( share_git_run(change_probe_runs(), root.clone(), || \
      async { tokio::task::yield_now().await; CLEAN_STATUS }), share_git_run(change_probe_runs(), nested, \
      || async { tokio::task::yield_now().await; DIRTY_STATUS }), share_git_status_run(root, || async { tokio::task::yield_now().await; \
      DIRTY_STATUS }), )" };
  { source = "git-utils/src/status_tests.rs"; line = 368; path = "tokio::join"; text = "tokio::join!( share_git_status_run(first_key, move || async move \
      { first_scan_count.fetch_add(1, Ordering::Relaxed); tokio::time::sleep(Duration::from_millis(25)).await; \
      CLEAN_STATUS }), share_git_status_run(second_key, move || async move { second_scan_count.fetch_add(1, \
      Ordering::Relaxed); tokio::time::sleep(Duration::from_millis(25)).await; DIRTY_STATUS }), )" };
  { source = "git-utils/src/trust.rs"; line = 192; path = "tokio::join"; text = "tokio::join!( read_metadata_file(fs, &worktree_gitdir_uri), read_metadata_file(fs, \
      &commondir_uri), )" };
  { source = "git-utils/src/trust.rs"; line = 218; path = "tokio::join"; text = "tokio::join!( fs.canonicalize(&registered_checkout_uri, /*sandbox*/ \
      None), fs.canonicalize(&checkout_uri, /*sandbox*/ None), fs.canonicalize(&linked_common_dir_uri, /*sandbox*/ \
      None), )" };
  { source = "tools/src/catalog_tool_message.rs"; line = 37; path = "tracing::warn"; text = "tracing::warn!( tool = %tool.name, reason, \"Invalid catalog tool \
      parameters; using bundled parameters\" )" };
]
