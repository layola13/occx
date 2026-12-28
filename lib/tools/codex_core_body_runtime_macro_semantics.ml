(* Completeness deepening round 33 (2026-12-25, tools
   line): body-level runtime macros -- tracing
   observability + async coordination (553 occurrences
   over the 18 owning crates; see
   codex_body_runtime_macro_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  This module bodies the
   core/tools + core/unified_exec share: 118
   occurrences (warn 20, error 6, event 6, debug 2,
   info 2, trace 1, info_span 1, trace_span 4,
   select 30, join 4, try_join 1, pin 20, poll 21;
   test-file 45) semantic 1:1, each occurrence a
   record of source, line, macro path and invocation
   text verbatim with whitespace outside string
   literals collapsed, in source order; nested
   invocations are separate occurrences.  ococ
   overlap: none (OCaml has no Rust tracing/tokio
   macro surface); registered only, no replacement. *)

open Codex_body_runtime_macro_semantics

let bodied_occurrences = 118

let all_occurrences : runtime_macro list = [
  { source = "core/src/tools/approvals.rs"; line = 518; path = "error"; text = "error!(\"Tool approval received ApprovedMcpPolicyAmendment\")" };
  { source = "core/src/tools/approvals.rs"; line = 795; path = "warn"; text = "warn!(\"network Guardian review task failed: {err}\")" };
  { source = "core/src/tools/approvals_tests.rs"; line = 161; path = "tokio::pin"; text = "tokio::pin!(approval)" };
  { source = "core/src/tools/approvals_tests.rs"; line = 163; path = "tokio::select"; text = "tokio::select! { resolution = &mut approval => panic!(\"expected \
      a user prompt, got {resolution:?}\"), event = events.recv() => { let codex_protocol::protocol::EventMsg::ExecApprovalRequest(request) \
      = event.context(\"receive user prompt\")?.msg else { panic!(\"expected a command approval prompt\"); \
      }; assert_eq!(request.cwd, codex_utils_path_uri::LegacyAppPathString::from(cwd)); assert_eq!(request.command, \
      vec![\"npm\", \"install\"]); session.notify_approval(&request.call_id, ReviewDecision::Approved).await; \
      } }" };
  { source = "core/src/tools/approvals_tests.rs"; line = 234; path = "tokio::select"; text = "tokio::select! { resolution = session.request_reviewer_approval(&action, \
      &context, prompt) => { panic!(\"expected a user approval request, got {resolution:?}\"); } event = \
      events.recv() => { let codex_protocol::protocol::EventMsg::ElicitationRequest(request) = event.expect(\"receive \
      user approval request\").msg else { panic!(\"expected an MCP user approval request\"); }; assert_eq!(request.server_name, \
      \"example\"); assert_eq!( request.id, codex_protocol::mcp::RequestId::String( \"mcp_tool_call_approval_mcp-override\".to_string() \
      ) ); } }" };
  { source = "core/src/tools/call_trace.rs"; line = 47; path = "tracing::event"; text = "tracing::event!( name: \"codex.tool_call_received\", target: \"codex_otel.trace_safe\", \
      tracing::Level::INFO, event.name = \"codex.tool_call_received\", conversation.id = %thread_id, turn_id, \
      call_id, tool_name = tool_name.name.as_str(), tool_namespace = namespace(tool_name), tool_source = \
      source.as_str(), cell.id = cell_id, runtime_tool_call_id, )" };
  { source = "core/src/tools/call_trace.rs"; line = 75; path = "tracing::event"; text = "tracing::event!( name: \"codex.tool_result_ready\", target: \"codex_otel.trace_safe\", \
      tracing::Level::INFO, event.name = \"codex.tool_result_ready\", dispatch_to_result_ready_ms = dispatch_to_result_ready.as_secs_f64() \
      * 1000.0, conversation.id = %thread_id, turn_id, call_id, tool_name = tool_name.name.as_str(), tool_namespace \
      = namespace(tool_name), tool_source = source.as_str(), )" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 224; path = "tokio::select"; text = "tokio::select! { _ = &mut shutdown_rx => break, message = dispatch_rx.recv() \
      => message.ok(), }" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 323; path = "tokio::pin"; text = "tokio::pin!(invocation)" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 324; path = "tokio::select"; text = "tokio::select! { biased; _ = cancellation_token.cancelled() => invocation.await, \
      response = &mut invocation => response, }" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 389; path = "tokio::select"; text = "tokio::select! { changed = ready_rx.changed() => { if changed.is_err() \
      { return false; } } _ = cancellation_token.cancelled() => return false, }" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 448; path = "tokio::select"; text = "tokio::select! { response = response_rx => response .map_err(|_| \
      \"code mode nested tool dispatcher stopped\".to_string())?, _ = cancellation_token.cancelled() => { \
      Err(\"code mode nested tool call cancelled\".to_string()) } }" };
  { source = "core/src/tools/code_mode/delegate.rs"; line = 489; path = "tokio::select"; text = "tokio::select! { response = response_rx => response .map_err(|_| \
      \"code mode notification dispatcher stopped\".to_string())?, _ = cancellation_token.cancelled() => \
      { Err(\"code mode notification cancelled\".to_string()) } }" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 230; path = "futures::poll"; text = "futures::poll!(callback.as_mut())" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 194; path = "tracing::warn"; text = "tracing::warn!(%cell_id, %error, \"failed to terminate interrupted \
      code-mode cell\")" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 256; path = "tokio::select"; text = "tokio::select! { biased; _ = self.shutdown_token.cancelled() => { \
      return Err(\"code mode session is shutting down\".to_string()); } session = async { if self.heartbeat_interval_s \
      == 0 { self.session_provider.create_session().await } else { self.session_provider.create_session_with_options(CodeModeSessionOptions \
      { heartbeat_interval_s: self.heartbeat_interval_s, ..self.session_provider.default_session_options() \
      }).await } } => session?, }" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 378; path = "tracing::event"; text = "tracing::event!( name: \"codex.code_mode.nested_tool_dispatched\", \
      target: \"codex_otel.trace_safe\", tracing::Level::INFO, event.name = \"codex.code_mode.nested_tool_dispatched\", \
      tool_name = tool_name.name.as_str(), tool_namespace = call_trace::namespace(&tool_name), tool_source \
      = \"code_mode\", conversation.id = %thread_id, turn_id = turn_id.as_str(), cell.id = telemetry::trace_id(cell_id.as_str()), \
      runtime_tool_call_id = telemetry::trace_id(&runtime_tool_call_id), call_id = call_id.as_str(), )" };
  { source = "core/src/tools/code_mode/telemetry.rs"; line = 77; path = "tracing::info"; text = "tracing::info!( target: \"codex_code_mode::timing\", { event.name \
      = \"codex.code_mode.host_timing\", conversation_id = %self.thread_id, turn_id = %self.turn_id, call_id \
      = %self.call_id, cell_id = self.cell_id.as_deref(), tool_name = self.tool_name, code_mode_host_duration_ns, \
      }, \"code-mode host operation completed\" )" };
  { source = "core/src/tools/code_mode/telemetry.rs"; line = 153; path = "tracing::event"; text = "tracing::event!( name: \"codex.code_mode.nested_tool_dispatch_interrupted\", \
      target: \"codex_otel.trace_safe\", parent: &self.span, tracing::Level::INFO, event.name = \"codex.code_mode.nested_tool_dispatch_interrupted\", \
      conversation.id = %self.thread_id, call_id = self.call_id.as_str(), outcome, )" };
  { source = "core/src/tools/code_mode/wait_spec.rs"; line = 50; path = "tracing::warn"; text = "tracing::warn!( tool = codex_code_mode::WAIT_TOOL_NAME, reason, \"Invalid \
      catalog tool parameters; using bundled parameters\" )" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 528; path = "tracing::trace"; text = "tracing::trace!(\"Failed to parse apply_patch input, {error:?}\")" };
  { source = "core/src/tools/handlers/current_time.rs"; line = 109; path = "tracing::error"; text = "tracing::error!( thread_id = %invocation.session.thread_id, turn_id \
      = %invocation.step_context.turn.sub_id, \"failed to read current time for the clock tool; the clock \
      provider may be stalled\" )" };
  { source = "core/src/tools/handlers/dynamic.rs"; line = 328; path = "warn"; text = "warn!(\"Overwriting existing pending dynamic tool call for call_id: \
      {event_id}\")" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 208; path = "warn"; text = "warn!( plugin_id, error = %err, \"failed to hydrate selected recommended \
      plugin install metadata\" )" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 358; path = "warn"; text = "warn!( error = %err, tool_id = tool.id(), \"failed to persist disabled \
      tool suggestion\" )" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 438; path = "tokio::join"; text = "tokio::join!( refresh_remote_installed_plugins_cache_after_install( \
      session, turn, auth, plugin.id.as_str(), ), refresh_missing_requested_connectors( session, turn, mcp, \
      auth, &plugin.app_connector_ids, plugin.id.as_str(), ) )" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 500; path = "warn"; text = "warn!( \"failed to refresh remote installed plugins cache after plugin \
      install request for {tool_id}: {err:#}\" )" };
  { source = "core/src/tools/handlers/request_plugin_install.rs"; line = 536; path = "warn"; text = "warn!( \"failed to refresh codex apps tools cache after plugin install \
      request for {tool_id}: {err:#}\" )" };
  { source = "core/src/tools/handlers/request_user_input_async.rs"; line = 72; path = "tracing::warn"; text = "tracing::warn!( tool = TOOL_NAME, reason, \"Invalid catalog tool \
      parameters; using bundled parameters\" )" };
  { source = "core/src/tools/handlers/sleep.rs"; line = 119; path = "tokio::pin"; text = "tokio::pin!(sleep)" };
  { source = "core/src/tools/handlers/sleep.rs"; line = 120; path = "tokio::select"; text = "tokio::select! { result = &mut sleep => result.map(|()| false), result \
      = activity_rx.changed() => { if result.is_ok() { Ok(true) } else { sleep.await.map(|()| false) } } \
      }" };
  { source = "core/src/tools/handlers/sleep.rs"; line = 134; path = "tracing::error"; text = "tracing::error!( thread_id = %session.thread_id, turn_id = %turn.sub_id, \
      \"failed to read current time for the sleep tool; the clock provider may be stalled\" )" };
  { source = "core/src/tools/handlers/tool_search.rs"; line = 469; path = "tokio::try_join"; text = "tokio::try_join!( first.search(\"Create events\", /*limit*/ 1, select), \
      second.search(\"Create events\", /*limit*/ 1, select), )" };
  { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 36; path = "pin"; text = "pin!(handler.search(\"Create events\", /*limit*/ 1, select))" };
  { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 37; path = "futures::poll"; text = "futures::poll!(&mut search)" };
  { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 40; path = "pin"; text = "pin!(handler.search(\"Create events\", /*limit*/ 1, select))" };
  { source = "core/src/tools/handlers/tool_search_index_tests.rs"; line = 41; path = "futures::poll"; text = "futures::poll!(&mut search)" };
  { source = "core/src/tools/handlers/wait_for_environment.rs"; line = 76; path = "tracing::warn"; text = "tracing::warn!( \"oversized wait_for_environment tool configuration; \
      falling back to Core defaults\" )" };
  { source = "core/src/tools/metadata_metrics.rs"; line = 41; path = "tracing::warn"; text = "tracing::warn!(\"tool metadata shedding metric failed: {error}\")" };
  { source = "core/src/tools/multi_agent_tool.rs"; line = 73; path = "tracing::warn"; text = "tracing::warn!(tool = %handler.tool_name(), reason, \"Invalid catalog \
      tool parameters; using bundled parameters\")" };
  { source = "core/src/tools/network_approval.rs"; line = 406; path = "tracing::debug"; text = "tracing::debug!( name: \"codex.network_approval.queued\", execution_id \
      = self.key.execution_id.as_deref(), \"waiting for the current endpoint approval\" )" };
  { source = "core/src/tools/network_approval.rs"; line = 1097; path = "warn"; text = "warn!(\"{message}\")" };
  { source = "core/src/tools/network_approval.rs"; line = 1143; path = "error"; text = "error!(\"centralized network approval returned an invalid decision\")" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 80; path = "tokio::select"; text = "tokio::select! { () = finish.cancelled() => {} () = cancellation.cancelled() \
      => {} }" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 104; path = "tokio::pin"; text = "tokio::pin!(decision)" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 107; path = "tokio::select"; text = "tokio::select! { result = &mut decision => panic!(\"expected pending \
      approval, got {result:?}\"), event = events.recv() => { if let EventMsg::ExecApprovalRequest(approval) \
      = event.unwrap().msg { break approval; } } }" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 190; path = "std::pin::pin"; text = "std::pin::pin!(tokio::task::unconstrained(waiter.as_mut()))" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 203; path = "poll"; text = "poll!(decision.as_mut())" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 207; path = "poll"; text = "poll!(decision.as_mut())" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 516; path = "tokio::pin"; text = "tokio::pin!(decision, snapshot)" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 517; path = "poll"; text = "poll!(decision.as_mut())" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 518; path = "poll"; text = "poll!(snapshot.as_mut())" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 527; path = "tokio::join"; text = "tokio::join!(decision, snapshot)" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 615; path = "tokio::pin"; text = "tokio::pin!(first_waiter, second_waiter)" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 616; path = "poll"; text = "poll!(first_waiter.as_mut())" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 617; path = "poll"; text = "poll!(second_waiter.as_mut())" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 621; path = "tokio::join"; text = "tokio::join!(first_waiter, second_waiter)" };
  { source = "core/src/tools/parallel.rs"; line = 310; path = "trace_span"; text = "trace_span!( \"dispatch_tool_call_with_code_mode_result\", otel.name \
      = %call.tool_name, tool_name = %call.tool_name, thread.id = %session.thread_id, conversation.id = %session.thread_id, \
      turn.id = %turn.sub_id, turn_id = %turn.sub_id, tool_source = trace_source.as_str(), call_id = call.call_id.as_str(), \
      codex.tool.phase = \"dispatch\", aborted = false, )" };
  { source = "core/src/tools/parallel.rs"; line = 342; path = "trace_span"; text = "trace_span!(\"tool_dispatch.wait_until_ready\")" };
  { source = "core/src/tools/parallel.rs"; line = 350; path = "trace_span"; text = "trace_span!(\"tool_dispatch.parallel_lock\")" };
  { source = "core/src/tools/parallel.rs"; line = 356; path = "trace_span"; text = "trace_span!(\"tool_dispatch.exclusive_lock\")" };
  { source = "core/src/tools/parallel.rs"; line = 439; path = "tokio::select"; text = "tokio::select! { res = &mut dispatch_handle => res.map_err(join_error)?, \
      _ = cancellation_token.cancelled() => { // Dynamic handlers observe the token and publish their terminal \
      item themselves. if finishes_on_cancellation || call_state.terminal_outcome.get().is_some() || dispatch_handle.is_finished() \
      { dispatch_handle.await.map_err(join_error)? } else { let secs = started.elapsed().as_secs_f32().max(0.1); \
      abort_dispatch_span.record(\"aborted\", true); dispatch_handle.abort(); match dispatch_handle.await \
      { Ok(result) => result, Err(err) if err.is_cancelled() => { record_result_ready(&abort_turn.sub_id, \
      &call.tool_name, &call.call_id); Err(ToolDispatchError::Aborted(ToolAbort::User(secs))) } Err(err) \
      => Err(Self::tool_task_join_error(err).into()), } } }, }" };
  { source = "core/src/tools/parallel.rs"; line = 629; path = "info"; text = "info!( event.name = \"codex.tool_call\", trace_id = %codex_otel::current_span_trace_id().unwrap_or_default(), \
      conversation.id = %self.conversation_id, turn_id = %self.turn_id, tool_name = %self.tool_name, call_id \
      = %self.call_id, tool_source = \"direct\", execution_started = execution_started_at.is_some(), dispatch_duration_ms \
      = $dispatch_duration_ms, handler_duration_ms = $handler_duration_ms, total_duration_ms = $total_duration_ms, \
      \"tool call completed\" )" };
  { source = "core/src/tools/parallel.rs"; line = 1157; path = "tokio::pin"; text = "tokio::pin!(response)" };
  { source = "core/src/tools/parallel.rs"; line = 1194; path = "futures::poll"; text = "futures::poll!(response.as_mut())" };
  { source = "core/src/tools/parallel_trace_tests.rs"; line = 83; path = "tracing::info_span"; text = "tracing::info_span!(\"caller_turn\")" };
  { source = "core/src/tools/registry.rs"; line = 651; path = "tracing::warn"; text = "tracing::warn!(tool_name = %tool_name, \"skipping external tool with \
      reserved name\")" };
  { source = "core/src/tools/registry.rs"; line = 665; path = "tracing::warn"; text = "tracing::warn!( tool_name = %entry.key(), \"skipping duplicate external \
      tool that is already registered\" )" };
  { source = "core/src/tools/registry.rs"; line = 996; path = "tracing::event"; text = "tracing::event!( target: \"codex_otel.log_only\", tracing::Level::INFO, \
      event.name = \"codex.guardian_probe_comparison\", stage = \"tool\", thread_id = %invocation.session.thread_id, \
      turn_id = %invocation.step_context.turn.sub_id, call_id = %invocation.call_id, model = %invocation.step_context.settings.model_info.slug, \
      guardian_context_mode = crate::context::GuardianContextMode::from_history(conversation_history.as_ref()).as_str(), \
      scope = match invocation.source { ToolCallSource::Direct | ToolCallSource::DirectPlaintextMessage => \
      \"tool_item\", ToolCallSource::CodeMode { .. } => \"enclosing_item\", }, probe_review = match invocation.step_context.guardian_probe \
      { Some(true) => \"required\", Some(false) => \"not_required\", None => \"not_reported\", }, \"Guardian \
      probe comparison\" )" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 492; path = "tracing::warn"; text = "tracing::warn!(\"{message}\")" };
  { source = "core/src/tools/runtimes/unified_exec/launch.rs"; line = 175; path = "tracing::warn"; text = "tracing::warn!(%err, \"failed to publish unified exec launch failure\")" };
  { source = "core/src/tools/spec_plan.rs"; line = 415; path = "tracing::warn"; text = "tracing::warn!( tool_name = %tool_name, \"Ignoring MCP/app omit_tools_from \
      because code_mode_only_strict_3p_tools is enabled\" )" };
  { source = "core/src/tools/spec_plan.rs"; line = 883; path = "tracing::warn"; text = "tracing::warn!( tool_name = %tool.runtime.tool_name().with_default_namespace(), \
      \"Deferring third-party tool because code_mode_only_strict_3p_tools is enabled\" )" };
  { source = "core/src/tools/spec_plan.rs"; line = 1282; path = "tracing::warn"; text = "tracing::warn!( tool_name = %tool_name, code_mode_name = %code_mode_name, \
      \"skipping tool with a duplicate normalized code-mode name\" )" };
  { source = "core/src/tools/spec_plan.rs"; line = 2137; path = "tracing::error"; text = "tracing::error!( \"Failed to convert dynamic tool {:?} to OpenAI \
      tool\", tool.name )" };
  { source = "core/src/tools/spec_plan.rs"; line = 2150; path = "tracing::error"; text = "tracing::error!( \"Failed to convert dynamic tool {:?}.{:?} to OpenAI \
      tool\", namespace.name, tool.name )" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 80; path = "tokio::select"; text = "tokio::select! { _ = exit_token.cancelled(), if grace_sleep.is_none() \
      => { let deadline = Instant::now() + TRAILING_OUTPUT_GRACE; grace_sleep.replace(Box::pin(tokio::time::sleep_until(deadline))); \
      } _ = async { if let Some(sleep) = grace_sleep.as_mut() { sleep.as_mut().await; } }, if grace_sleep.is_some() \
      => { break; } _ = output_closed.cancelled(), if grace_sleep.is_some() => break, received = receiver.recv() \
      => { let chunk = match received { Ok(chunk) => chunk, Err(RecvError::Lagged(_)) => continue, Err(RecvError::Closed) \
      => break, }; output.push(chunk).await; } }" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 91; path = "tokio::pin"; text = "tokio::pin!(collect)" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 92; path = "futures::poll"; text = "futures::poll!(&mut collect)" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 96; path = "futures::poll"; text = "futures::poll!(&mut collect)" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 139; path = "tokio::pin"; text = "tokio::pin!(collected)" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 207; path = "tokio::pin"; text = "tokio::pin!(drained)" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 255; path = "tokio::pin"; text = "tokio::pin!(drained)" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 300; path = "tokio::pin"; text = "tokio::pin!(drained)" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 361; path = "tokio::pin"; text = "tokio::pin!(sleep)" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 503; path = "tokio::select"; text = "tokio::select! { result = &mut launch => panic!(\"launch ended before \
      approval: {result:?}\"), event = events.recv() => if let EventMsg::ExecApprovalRequest(approval) = \
      event?.msg { break approval.effective_approval_id(); } }" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1133; path = "tokio::join"; text = "tokio::join!( write_stdin( &session, &turn, process_id, input, /*yield_time_ms*/ \
      250 ), review )" };
  { source = "core/src/unified_exec/oneshot.rs"; line = 81; path = "tokio::select"; text = "tokio::select! { biased; _ = context.cancellation_token.cancelled() \
      => { if let Some(process) = process.get() { if !process.has_exited() && let Err(err) = process.terminate_confirmed().await \
      { process.fail_and_terminate(err.to_string()); } // An exited remote shell can still have open output \
      pipes. process.cancellation_token().cancel(); let _ = execution.await; } return ( Err(UnifiedExecError::process_failed(\"command \
      cancelled\".into())), \"cancelled\", ); } result = &mut execution => result, }" };
  { source = "core/src/unified_exec/process.rs"; line = 382; path = "tokio::select"; text = "tokio::select! { _ = self.output.output_closed.cancelled() => {} \
      _ = self.output.output_notify.notified() => {} _ = tokio::time::sleep(Duration::from_millis(20)) => \
      {} }" };
  { source = "core/src/unified_exec/process.rs"; line = 517; path = "tokio::pin"; text = "tokio::pin!(drain)" };
  { source = "core/src/unified_exec/process.rs"; line = 521; path = "tokio::select"; text = "tokio::select! { received = events.recv() => Some(received), guard \
      = &mut drain, if output_drain_policy == OutputDrainPolicy::WaitForOutputClosure && !final_drain => \
      { // Later polls must remain able to collect output while this read recovers. drop(guard); final_drain \
      = true; None } }" };
  { source = "core/src/unified_exec/process.rs"; line = 687; path = "tokio::select"; text = "tokio::select! { chunk = stdout.recv(), if stdout_open => (ExecOutputStream::Stdout, \
      chunk), chunk = stderr.recv(), if stderr_open => (ExecOutputStream::Stderr, chunk), }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 358; path = "tokio::select"; text = "tokio::select! { biased; _ = approval.remote_decisions_drained() \
      => {} _ = wait_for_late_network_denial(&network_cancelled) => {} }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 421; path = "tokio::select"; text = "tokio::select! { _ = network_cancelled.cancelled() => true, _ = process_exited.cancelled() \
      => { if process.upgrade().is_none() { return; } // A yielded process stays registered until its next \
      poll. wait_for_late_network_denial(&network_cancelled).await } }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 512; path = "tokio::select"; text = "tokio::select! { biased; _ = dropped.cancelled() => { if !publishing.load(Ordering::Relaxed) \
      { return Err(UnifiedExecError::Cancelled); } child.cancellation_token.cancel(); command.await } result \
      = &mut command => result, }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 602; path = "tokio::select"; text = "tokio::select! { biased; _ = context.cancellation_token.cancelled(), \
      if completion.is_some() || publication.is_some() => { attribution_interrupted = true; // Reading the \
      optional metrics file would wait on the same filesystem. metrics_sidecar = None; None } attribution \
      = lookup => attribution, true = stop_on_cancel(), if resumable => None, }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 675; path = "tokio::select"; text = "tokio::select! { biased; true = stop_on_cancel(), if resumable => \
      (Some(begin), None), interaction = &mut begin => (None, interaction), }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 691; path = "tokio::select"; text = "tokio::select! { biased; true = stop_on_cancel(), if resumable => \
      None, store = self.process_store.lock() => Some(store), }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 768; path = "tokio::select"; text = "tokio::select! { biased; _ = context.cancellation_token.cancelled() \
      => None, output = Self::collect_output_until_deadline( process.output_handles(), delivery, deadline, \
      ) => Some(output), }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 917; path = "tokio::select"; text = "tokio::select! { biased; _ = context.cancellation_token.cancelled(), \
      if resumable => {} () = initial_exec_command_guard.finish_plugin_metrics(context, exit) => {} }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1475; path = "tracing::event"; text = "tracing::event!( name: \"codex.unified_exec.process_start_requested\", \
      target: \"codex_otel.trace_safe\", tracing::Level::INFO, event.name = \"codex.unified_exec.process_start_requested\", \
      unified_exec_process_id = process_id, process.id = params.process_id.as_str(), )" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1731; path = "tokio::select"; text = "tokio::select! { _ = notified => {} _ = output_closed.cancelled() \
      => {} _ = tokio::time::sleep(close_wait_remaining) => break StopReason::PostExitDeadline, _ = Self::wait_for_pause_change(pause_state.as_ref()) \
      => {} }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1740; path = "tokio::select"; text = "tokio::select! { _ = notified => {} _ = cancellation_token.cancelled() \
      => {} _ = tokio::time::sleep(remaining) => break StopReason::Deadline, _ = Self::wait_for_pause_change(pause_state.as_ref()) \
      => {} }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1782; path = "tokio::select"; text = "tokio::select! { biased; _ = pause.changed() => {} _ = tokio::time::sleep_until(deadline) \
      => break, }" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1789; path = "tokio::select"; text = "tokio::select! { biased; () = process.wait_for_exit() => {} () = \
      timeout => {} }" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 407; path = "tokio::pin"; text = "tokio::pin!(collect)" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 417; path = "futures::poll"; text = "futures::poll!(collect.as_mut())" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 423; path = "futures::poll"; text = "futures::poll!(collect.as_mut())" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 557; path = "tokio::pin"; text = "tokio::pin!(finish)" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 558; path = "futures::poll"; text = "futures::poll!(&mut finish)" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 567; path = "futures::poll"; text = "futures::poll!(&mut finish)" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 584; path = "futures::poll"; text = "futures::poll!(&mut finish)" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 677; path = "futures::poll"; text = "futures::poll!(&mut write)" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 685; path = "futures::poll"; text = "futures::poll!(&mut write)" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 167; path = "futures::poll"; text = "futures::poll!(&mut starting)" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 428; path = "tokio::pin"; text = "tokio::pin!(check)" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 430; path = "futures::poll"; text = "futures::poll!(check.as_mut())" };
  { source = "core/src/unified_exec/shell_snapshot.rs"; line = 167; path = "tracing::debug"; text = "tracing::debug!(\"failed to warm shell snapshot: {err}\")" };
]
