(* Completeness deepening round 40 (2026-12-25, tools
   line): body-level Option/Result constructor
   let-else bindings [let Some/Ok/Err(..) = .. else
   { .. };] (482 occurrences over the 18 owning
   crates; see codex_body_let_else_semantics for the
   census definition, the 64,250 primary-lens total
   and the shared semantic core).  This module bodies
   the remaining-crates share: 206 occurrences
   (test-file 26; code-mode-runtime 36, ext/goal 33, shell-command 32, git-utils 28, code-mode-host 24, tools 14, code-mode 13, file-watcher 12, apply-patch 3, execpolicy 3, file-search 3, code-mode-protocol 2, exec-server-protocol 2, file-system 1) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   ([Some]/[Ok]/[Err]), context (what immediately
   precedes the binding), terminator ([;] throughout)
   and binding text verbatim with whitespace outside
   string literals collapsed (line comments dropped
   where collapsing would let them swallow code), in
   source order.  ococ
   overlap: none (OCaml has no Rust let-else surface;
   its refutable bindings go through [match] and
   exceptions); registered only, no replacement. *)

open Codex_body_let_else_semantics

let bodied_occurrences = 206

let all_occurrences : let_else list = [
  { source = "apply-patch/src/invocation.rs"; line = 113; end_line = 115;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((shell, script)) = parse_shell_script(argv, cwd) else { \
      return MaybeApplyPatch::NotApplyPatch; };" };
  { source = "apply-patch/src/invocation.rs"; line = 246; end_line = 248;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(cd) = workdir else { return Ok(start); };" };
  { source = "apply-patch/tests/suite/scenarios.rs"; line = 92; end_line = 94;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(stripped) = path.strip_prefix(base).ok() else { \
      continue; };" };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 37; end_line = 39;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(proto::session_event::Event::Opened(opened)) = \
      event.event else { panic!(\"expected session opening\"); };" };
  { source = "code-mode-host/src/grpc/capacity_tests.rs"; line = 74; end_line = 76;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(error) = result else { \
      panic!(\"zero callback capacity must be rejected\"); };" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 108; end_line = 110;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(execution) = state.cells.get(&cell_id) else { return \
      Err(\"code-mode cell closed before dispatching its tool call\".to_string()); \
      };" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 183; end_line = 187;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(subscription_index) = \
      state.subscriptions.iter().position(|subscription| { \
      subscription.id == subscription_id && \
      !subscription.sender.is_closed() }) else { continue; };" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 188; end_line = 190;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(execution) = state.cells.get_mut(&cell_id) else { \
      return \
      Err(\"code-mode cell closed before dispatching its tool call\".to_string()); \
      };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 92; end_line = 94;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(proto::session_event::Event::Opened(opened)) = \
      event.event else { \
      panic!(\"expected the first session event to open its lease\"); };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 145; end_line = 147;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(proto::execute_event::Event::Started(started)) = \
      event.event else { \
      panic!(\"expected execution admission before its outcome\"); };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 202; end_line = 204;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(proto::execute_event::Event::Outcome(outcome)) = \
      event.event else { panic!(\"expected cell outcome\"); };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 205; end_line = 207;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let \
      Some(proto::execution_outcome::Outcome::Completed(completed)) = \
      outcome.outcome else { panic!(\"expected cell completion\"); };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 228; end_line = 230;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(proto::execute_event::Event::Outcome(yielded_outcome)) \
      = &yielded.event else { panic!(\"expected execution outcome\"); };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 261; end_line = 263;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let \
      Some(proto::wait_response::State::LiveCell(completed_outcome)) = \
      &completed.state else { \
      panic!(\"expected live-cell wait outcome\"); };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 547; end_line = 549;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let \
      Some(proto::session_event::Event::Notification(notification)) = \
      event.event else { panic!(\"expected pending notification\"); };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 607; end_line = 609;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(proto::execute_event::Event::Outcome(outcome)) = \
      outcome.event else { panic!(\"expected execution outcome\"); };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 647; end_line = 651;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(proto::execute_event::Event::Outcome(first)) = \
      execution.next().await.unwrap().unwrap().event else { \
      panic!(\"expected execution outcome\"); };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 691; end_line = 693;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(proto::wait_response::State::LiveCell(last)) = \
      response.state else { \
      panic!(\"expected final observation from the live cell\"); };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 695; end_line = 703;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let \
      Some(proto::execution_outcome::Outcome::Completed(proto::ExecutionCompleted \
      { error_text: Some(diagnostic), })) = &last.outcome else { \
      panic!( \
      \"expected completed failure with a diagnostic, got {:?}\", \
      last.outcome ); };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 731; end_line = 733;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(status) = result else { \
      panic!(\"unknown truncation mode should be rejected\"); };" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1294; end_line = 1296;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(grpc::session_event::Event::Opened(opened)) = \
      first.event else { \
      anyhow::bail!(\"raw gRPC session did not start with an opening event\"); \
      };" };
  { source = "code-mode-host/tests/grpc/network_policy_tests.rs"; line = 27; end_line = 29;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(error) = provider.create_session().await else { \
      anyhow::bail!(\"restricted endpoint created a session\") };" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 53; end_line = 55;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(grpc::session_event::Event::Opened(opened)) = \
      opened.event else { \
      anyhow::bail!(\"expected session opening event\"); };" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 80; end_line = 82;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(grpc::execute_event::Event::Started(started)) = \
      started.event else { \
      anyhow::bail!(\"expected execution admission\"); };" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 96; end_line = 98;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(grpc::execute_event::Event::Outcome(outcome)) = \
      result.event else { anyhow::bail!(\"expected execution outcome\"); \
      };" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 102; end_line = 104;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(grpc::execution_outcome::Outcome::Completed(completed)) \
      = outcome.outcome else { \
      anyhow::bail!(\"expected completed execution\"); };" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 174; end_line = 176;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(error_text) = error_text else { \
      anyhow::bail!(\"expected JS failure\"); };" };
  { source = "code-mode-protocol/src/description.rs"; line = 224; end_line = 226;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(pragma) = trimmed.strip_prefix(CODE_MODE_PRAGMA_PREFIX) \
      else { return Ok(args); };" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 164; end_line = 166;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(variants) = map.get(key).and_then(JsonValue::as_array) \
      else { continue; };" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 182; end_line = 185;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(CellCommand::Observe { observation, response_tx }) = \
      maybe_command else { cancellation_token.cancel(); continue; };" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 257; end_line = 322;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(event) = maybe_event else { runtime_closed = true; \
      yield_timer = None; yield_signal = None; if termination || \
      cancellation_token.is_cancelled() { finish_callbacks( \
      &callback_cancellation_token, &mut notification_tasks, &mut \
      tool_tasks, CallbackCompletion::Cancel, \
      task_failure_handler.as_ref(), ).await; finish_termination( \
      &cell_state, observer.take().map(|observer| \
      observer.response_tx), CellEvent::Terminated { content_items: \
      output.take(), }, ); break; } if !runtime_failure_reported && \
      let Some(task_failure_handler) = &task_failure_handler { \
      runtime_failure_reported = true; task_failure_handler( \
      \"code-mode V8 runtime thread ended unexpectedly\".to_string(), ); \
      } finish_callbacks( &callback_cancellation_token, &mut \
      notification_tasks, &mut tool_tasks, \
      CallbackCompletion::DrainNotifications, \
      task_failure_handler.as_ref(), ) .await; host \
      .commit_completion( HashMap::new(), || { \
      take_completed_event(&mut output, Some( \
      \"exec runtime ended unexpectedly\".to_string(), )) }, \
      Arc::clone(&cell_state), ) .await; match \
      cell_state.deliver_completion( observer.take().map(|observer| \
      observer.response_tx), ) { CompletionDelivery::Delivered => \
      break, CompletionDelivery::Buffered => {} \
      CompletionDelivery::Rejected(response_tx) => { \
      finish_termination( &cell_state, response_tx, \
      CellEvent::Terminated { content_items: output.take(), }, ); \
      break; } } continue; };" };
  { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 242; end_line = 248;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(response_tx) = response_tx else { *phase = \
      CellPhase::Completed { event, completed_at, }; return \
      CompletionDelivery::Buffered; };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 255; end_line = 257;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(item) = output.tail.pop_front() else { break; };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 279; end_line = 281;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(RetainedItem::Content(OutputItem::InputText { text })) \
      = self.tail.front() else { return; };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 303; end_line = 305;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(item) = self.tail.pop_front() else { \
      unreachable!(\"eviction requires a nonempty tail\"); };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 318; end_line = 320;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(item) = self.head.pop() else { \
      unreachable!(\"borrowed bytes require a prefix item\"); };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 459; end_line = 461;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(RetainedItem::Partial(text)) = output.tail.back_mut() \
      else { \
      unreachable!(\"the tail retains the end of the oversized error\"); \
      };" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 112; end_line = 114;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(RetainedItem::Partial(front)) = split.tail.front() else \
      { panic!(\"expected a partial suffix\") };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 41; end_line = 44;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(state) = scope.get_slot::<RuntimeState>() else { \
      throw_type_error(scope, \"runtime state unavailable\"); return; };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 49; end_line = 52;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(tool) = state.enabled_tools.get(tool_index) else { \
      throw_type_error(scope, \"tool callback data is out of range\"); \
      return; };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 56; end_line = 59;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(resolver) = v8::PromiseResolver::new(scope) else { \
      throw_type_error(scope, \"failed to create tool promise\"); \
      return; };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 63; end_line = 66;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = scope.get_slot_mut::<RuntimeState>() else { \
      throw_type_error(scope, \"runtime state unavailable\"); return; };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 271; end_line = 274;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(value) = value else { \
      retval.set(v8::undefined(scope).into()); return; };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 275; end_line = 278;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(value) = json_to_v8(scope, &value) else { \
      throw_type_error(scope, \"failed to load stored value\"); return; \
      };" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 122; end_line = 125;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(state) = scope.get_slot::<super::RuntimeState>() else { \
      super::value::throw_type_error(scope, \
      \"code-mode catalog is unavailable\"); return; };" };
  { source = "code-mode-runtime/src/runtime/mcp_result.rs"; line = 30; end_line = 32;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(mut object) = v8::Local::<v8::Object>::try_from(value) \
      else { return false; };" };
  { source = "code-mode-runtime/src/runtime/mcp_result.rs"; line = 37; end_line = 39;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(to_json) = v8::String::new(scope, \"toJSON\") else { \
      return false; };" };
  { source = "code-mode-runtime/src/runtime/mcp_result.rs"; line = 45; end_line = 47;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(prototype) = object.get_prototype(scope) else { return \
      false; };" };
  { source = "code-mode-runtime/src/runtime/mcp_result.rs"; line = 48; end_line = 50;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(parent) = v8::Local::<v8::Object>::try_from(prototype) \
      else { return prototype.is_null(); };" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 106; end_line = 108;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(pending_promise) = pending_promise else { return \
      CompletionState::Completed { error_text: None }; };" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 63; end_line = 65;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(timeout_id) = timeout_id_from_args(scope, args)? else { \
      return Ok(()); };" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 67; end_line = 69;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = scope.get_slot_mut::<RuntimeState>() else { \
      return Err(\"runtime state unavailable\".to_string()); };" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 86; end_line = 88;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(callback) = callback else { return Ok(()); };" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 112; end_line = 114;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(timeout_id) = args.get(0).number_value(scope) else { \
      return \
      Err(\"clearTimeout expects a numeric timeout id\".to_string()); };" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 97; end_line = 99;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some((scheme, _)) = image_url.split_once(':') else { return \
      Err(INVALID_IMAGE_URL_ERROR.to_string()); };" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 136; end_line = 138;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(image_url) = object.get(scope, image_url_key.into()) \
      else { return Ok(None); };" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 157; end_line = 159;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(JsonValue::Object(mut block)) = v8_value_to_json(scope, \
      value)? else { return Err(expects_message.to_string()); };" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 160; end_line = 162;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(item_type) = \
      block.get(\"type\").and_then(JsonValue::as_str) else { return \
      Err(expects_message.to_string()); };" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 223; end_line = 225;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some((scheme, _)) = audio_url.split_once(':') else { return \
      Err(INVALID_AUDIO_URL_ERROR.to_string()); };" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 260; end_line = 262;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(audio_url) = object.get(scope, audio_url_key.into()) \
      else { return Ok(None); };" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 303; end_line = 305;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(json) = stringify_json_value(scope, value)? else { \
      return Ok(None); };" };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 27; end_line = 29;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(state) = scope.get_slot_mut::<Failures>() else { \
      return; };" };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 79; end_line = 79;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(message) = message else { return };" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 117; end_line = 122;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(instance) = live .get(&packet.instance) .and_then(|(_, \
      instance)| instance.upgrade()) else { continue; };" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 205; end_line = 213;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(engine) = instances.get_mut(&instance.id) else { let \
      was_closed = instance.closed.swap(true, Ordering::AcqRel); let \
      error = (!was_closed).then_some(RuntimeMessage::Error { code: \
      ErrorCode::ExecutionFailed, script_error: None, }); \
      send_close(&outgoing_tx, instance, error)?; continue; };" };
  { source = "code-mode/src/grpc_session/completion_tests.rs"; line = 32; end_line = 35;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let \
      Some(grpc::complete_tool_call_request::Outcome::Failed(failure)) \
      = completion.outcome else { \
      panic!(\"expected a failed tool completion\"); };" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 234; end_line = 234;
    kind = "Err"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Err(error) = &result else { return result };" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 264; end_line = 266;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(grpc::session_event::Event::Opened(opened)) = \
      first.event else { return \
      Err(\"gRPC code-mode session lease omitted its opening event\".into()); \
      };" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 386; end_line = 388;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(inner) = self.inner.take() else { return; };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 54; end_line = 56;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((cell_id, delegate)) = cell else { return; };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 191; end_line = 193;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(grpc::execute_event::Event::Started(started)) = \
      first.event else { return \
      Err(\"gRPC code-mode execution omitted its starting event\".to_string()); \
      };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 394; end_line = 396;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(mut client) = session.client() else { return; };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 511; end_line = 513;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(wait_id) = self.wait_id.take() else { return; };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 520; end_line = 522;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(mut client) = session.client() else { return; };" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 232; end_line = 236;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(execution) = \
      self.executions.get_mut(&call.execution_id) else { \
      self.seen_invocations.remember(invocation_id); \
      self.cancelled_invocations.remove(&invocation_id); return \
      Ok(CallbackAdmission::Closed); };" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 248; end_line = 252;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(name) = call.tool_name.as_ref() else { return \
      Ok(CallbackAdmission::Rejected( \
      \"code-mode tool invocation omitted its tool name\".to_string(), \
      )); };" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 293; end_line = 295;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(execution) = \
      self.executions.get_mut(&notification.execution_id) else { \
      return Ok(CallbackAdmission::Closed); };" };
  { source = "code-mode/src/grpc_session/state.rs"; line = 358; end_line = 360;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(execution) = \
      self.executions.get_mut(&closed.execution_id) else { return \
      Ok(None); };" };
  { source = "exec-server-protocol/src/rpc.rs"; line = 108; end_line = 112;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(remaining) = self.remaining.checked_sub(1) else { \
      return Err(de::Error::custom(format!( \
      \"JSON-RPC message exceeds the limit of {MAX_JSONRPC_VALUE_NODES} JSON values\" \
      ))); };" };
  { source = "exec-server-protocol/src/rpc.rs"; line = 190; end_line = 192;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(first_key) = object.next_key::<String>()? else { return \
      Ok(Value::Object(Map::new())); };" };
  { source = "execpolicy/src/parser.rs"; line = 441; end_line = 446;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(path_name) = executable_path_lookup_key(path.as_path()) \
      else { return Err(Error::InvalidRule(format!( \
      \"host_executable path `{raw}` must have basename `{name}`\" )) \
      .into()); };" };
  { source = "execpolicy/src/sandbox_migration.rs"; line = 105; end_line = 110;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(pattern) = line .strip_prefix(\"prefix_rule(pattern=\") \
      .and_then(|line| line.strip_suffix(r#\", decision=\"allow\")\"#)) \
      else { return false; };" };
  { source = "execpolicy/src/sandbox_migration.rs"; line = 111; end_line = 113;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(prefix) = serde_json::from_str::<Vec<String>>(pattern) \
      else { return false; };" };
  { source = "ext/goal/src/accounting.rs"; line = 129; end_line = 131;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(turn) = inner.turns.get_mut(turn_id) else { return; };" };
  { source = "ext/goal/src/accounting.rs"; line = 177; end_line = 179;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(turn) = inner.turns.get_mut(turn_id) else { return; };" };
  { source = "ext/goal/src/api.rs"; line = 118; end_line = 120;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(runtime) = self.runtime_for_thread(thread_id) else { \
      return Ok(()); };" };
  { source = "ext/goal/src/extension.rs"; line = 122; end_line = 124;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(thread_id) = \
      ThreadId::from_string(input.thread_store.level_id()) else { \
      return; };" };
  { source = "ext/goal/src/extension.rs"; line = 173; end_line = 175;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(runtime) = goal_runtime_handle(input.thread_store) else \
      { return; };" };
  { source = "ext/goal/src/extension.rs"; line = 188; end_line = 190;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(runtime) = goal_runtime_handle(input.thread_store) else \
      { return; };" };
  { source = "ext/goal/src/extension.rs"; line = 246; end_line = 248;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(runtime) = goal_runtime_handle(input.thread_store) else \
      { return; };" };
  { source = "ext/goal/src/extension.rs"; line = 253; end_line = 256;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(token_usage_at_turn_start) = \
      input.token_usage_at_turn_start else { \
      tracing::warn!(\"skipping goal turn accounting: token baseline unavailable\"); \
      return; };" };
  { source = "ext/goal/src/extension.rs"; line = 259; end_line = 261;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(_turn_start_permit) = \
      accounting.turn_start_permit().await else { return; };" };
  { source = "ext/goal/src/extension.rs"; line = 283; end_line = 290;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Ok(goal) = self .state_dbs .thread_goals() \
      .get_thread_goal(runtime.thread_id()) .await else { return; };" };
  { source = "ext/goal/src/extension.rs"; line = 322; end_line = 324;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(runtime) = goal_runtime_handle(input.thread_store) else \
      { return; };" };
  { source = "ext/goal/src/extension.rs"; line = 388; end_line = 390;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(runtime) = goal_runtime_handle(input.thread_store) else \
      { return; };" };
  { source = "ext/goal/src/extension.rs"; line = 431; end_line = 433;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(runtime) = goal_runtime_handle(input.thread_store) else \
      { return; };" };
  { source = "ext/goal/src/extension.rs"; line = 469; end_line = 471;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(runtime) = goal_runtime_handle(thread_store) else { \
      return; };" };
  { source = "ext/goal/src/extension.rs"; line = 492; end_line = 494;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(runtime) = goal_runtime_handle(input.thread_store) else \
      { return; };" };
  { source = "ext/goal/src/extension.rs"; line = 572; end_line = 574;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(runtime) = goal_runtime_handle(thread_store) else { \
      return Vec::new(); };" };
  { source = "ext/goal/src/metrics.rs"; line = 33; end_line = 35;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(client) = &self.metrics_client else { return; };" };
  { source = "ext/goal/src/metrics.rs"; line = 48; end_line = 50;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(client) = &self.metrics_client else { return; };" };
  { source = "ext/goal/src/metrics.rs"; line = 84; end_line = 86;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(metrics_client) = self.metrics_client.as_ref() else { \
      return; };" };
  { source = "ext/goal/src/metrics.rs"; line = 127; end_line = 129;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(metrics_client) = self.metrics_client.as_ref() else { \
      return; };" };
  { source = "ext/goal/src/runtime.rs"; line = 309; end_line = 315;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(accounting_goal_id) = self .inner .accounting_state \
      .current_active_goal_id_for_turn(turn_id) else { return Ok(()); \
      };" };
  { source = "ext/goal/src/runtime.rs"; line = 332; end_line = 334;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(expected_goal_id) = \
      accounting.empty_response_goal(turn_id) else { return Ok(()); };" };
  { source = "ext/goal/src/runtime.rs"; line = 358; end_line = 368;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(active_goal) = self .inner .state_dbs .thread_goals() \
      .get_thread_goal(self.thread_id()) .await .map_err(|err| \
      err.to_string())? else { \
      self.inner.accounting_state.clear_active_goal(); return Ok(()); \
      };" };
  { source = "ext/goal/src/runtime.rs"; line = 383; end_line = 400;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(goal) = self .inner .state_dbs .thread_goals() \
      .update_thread_goal( self.thread_id(), codex_state::GoalUpdate { \
      objective: None, status: Some(status), token_budget: None, \
      expected_goal_id: Some(active_goal.goal_id), }, ) .await \
      .map_err(|err| err.to_string())? else { return Ok(()); };" };
  { source = "ext/goal/src/runtime.rs"; line = 463; end_line = 466;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(thread) = self.live_thread().await else { \
      tracing::debug!(\"skipping goal continuation because live thread is unavailable\"); \
      return Ok(()); };" };
  { source = "ext/goal/src/runtime.rs"; line = 468; end_line = 478;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(goal) = self .inner .state_dbs .thread_goals() \
      .get_thread_goal(self.thread_id()) .await .map_err(|err| \
      err.to_string())? else { \
      self.inner.accounting_state.clear_active_goal(); return Ok(()); \
      };" };
  { source = "ext/goal/src/runtime.rs"; line = 539; end_line = 542;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(thread_manager) = self.inner.thread_manager.upgrade() \
      else { \
      tracing::debug!(\"skipping goal steering because thread manager is unavailable\"); \
      return; };" };
  { source = "ext/goal/src/runtime.rs"; line = 543; end_line = 546;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(thread) = \
      thread_manager.get_thread(self.inner.thread_id).await else { \
      tracing::debug!(\"skipping goal steering because live thread is unavailable\"); \
      return; };" };
  { source = "ext/goal/src/runtime.rs"; line = 564; end_line = 566;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(snapshot) = accounting.progress_snapshot(turn_id) else \
      { return Ok(None); };" };
  { source = "ext/goal/src/runtime.rs"; line = 626; end_line = 628;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(snapshot) = accounting.idle_progress_snapshot() else { \
      return Ok(None); };" };
  { source = "ext/goal/src/tool.rs"; line = 360; end_line = 362;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(turn_id) = self.accounting_state.current_turn_id() else \
      { return Ok(None); };" };
  { source = "ext/goal/src/tool.rs"; line = 372; end_line = 374;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(snapshot) = \
      self.accounting_state.progress_snapshot(turn_id.as_str()) else { \
      return Ok(None); };" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 173; end_line = 178;
    kind = "Err"; context = "block-head"; terminator = "semicolon";
    text = "let Err(error) = tool .handle(tool_call(&tool.tool_name().name, \
      \"ephemeral\", json!({}))) .await else { \
      panic!(\"ephemeral goal execution should fail\"); };" };
  { source = "file-search/src/lib.rs"; line = 194; end_line = 196;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(primary_search_directory) = search_directories.first() \
      else { \
      anyhow::bail!(\"at least one search directory is required\"); };" };
  { source = "file-search/src/lib.rs"; line = 439; end_line = 442;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((first_root, other_roots)) = roots.split_first() else { \
      let _ = inner.work_tx.send(WorkSignal::WalkComplete); return; };" };
  { source = "file-search/src/lib.rs"; line = 559; end_line = 561;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(signal) = signal else { break; };" };
  { source = "file-system/src/environment_accessor.rs"; line = 235; end_line = 237;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(file_system) = self.key.file_system.upgrade() else { \
      return Box::pin(async { Ok(None) }); };" };
  { source = "file-watcher/src/lib.rs"; line = 488; end_line = 490;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(subscriber) = state.subscribers.get_mut(&subscriber_id) \
      else { return false; };" };
  { source = "file-watcher/src/lib.rs"; line = 520; end_line = 522;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(subscriber) = state.subscribers.get_mut(&subscriber_id) \
      else { return false; };" };
  { source = "file-watcher/src/lib.rs"; line = 526; end_line = 528;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(inner) = &self.inner else { return false; };" };
  { source = "file-watcher/src/lib.rs"; line = 535; end_line = 537;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(watch) = \
      subscriber.watched_paths.get(&registration.key) else { return \
      false; };" };
  { source = "file-watcher/src/lib.rs"; line = 555; end_line = 557;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(subscriber) = state.subscribers.get_mut(&subscriber_id) \
      else { return; };" };
  { source = "file-watcher/src/lib.rs"; line = 558; end_line = 562;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(subscriber_watch_state) = \
      subscriber.watched_paths.get_mut(subscriber_watch) else { \
      continue; };" };
  { source = "file-watcher/src/lib.rs"; line = 571; end_line = 573;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(counts) = state.path_ref_counts.get_mut(&actual.path) \
      else { continue; };" };
  { source = "file-watcher/src/lib.rs"; line = 594; end_line = 596;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(subscriber) = state.subscribers.remove(&subscriber_id) \
      else { return; };" };
  { source = "file-watcher/src/lib.rs"; line = 600; end_line = 605;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(path_counts) = state .path_ref_counts \
      .get_mut(&subscriber_watch_state.actual.path) else { continue; \
      };" };
  { source = "file-watcher/src/lib.rs"; line = 642; end_line = 644;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(inner) = inner else { return; };" };
  { source = "file-watcher/src/lib.rs"; line = 651; end_line = 653;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(guard) = inner_guard.as_mut() else { return; };" };
  { source = "file-watcher/src/lib.rs"; line = 667; end_line = 669;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(next_mode) = next_mode else { return; };" };
  { source = "git-utils/src/apply.rs"; line = 200; end_line = 202;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(rest) = line.strip_prefix(\"diff --git \") else { \
      continue; };" };
  { source = "git-utils/src/apply.rs"; line = 203; end_line = 205;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((a, b)) = parse_diff_git_paths(rest) else { continue; \
      };" };
  { source = "git-utils/src/apply.rs"; line = 282; end_line = 285;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(next) = chars.next() else { out.push('\\\\'); break; };" };
  { source = "git-utils/src/baseline.rs"; line = 298; end_line = 300;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((bytes, mode)) = read_baseline_file(&path)? else { \
      continue; };" };
  { source = "git-utils/src/baseline.rs"; line = 387; end_line = 390;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((bytes, mode)) = read_baseline_file(&path)? else { \
      excluded.insert(relative_slash_path(root, &path)?); continue; };" };
  { source = "git-utils/src/branch.rs"; line = 26; end_line = 28;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(branch_ref) = resolve_branch_ref(repo_root.as_path(), \
      branch)? else { return Ok(None); };" };
  { source = "git-utils/src/diff_tests.rs"; line = 196; end_line = 196;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(line) = line else { break };" };
  { source = "git-utils/src/fsmonitor.rs"; line = 57; end_line = 62;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(config) = runner .run_probe(&[\"config\", \"--null\", \
      \"--get\", \"core.fsmonitor\"]) .await else { return \
      FsmonitorOverride::Disabled; };" };
  { source = "git-utils/src/fsmonitor.rs"; line = 63; end_line = 65;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(config) = config.strip_suffix(b\"\\0\") else { return \
      FsmonitorOverride::Disabled; };" };
  { source = "git-utils/src/fsmonitor.rs"; line = 69; end_line = 71;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Ok(config) = str::from_utf8(config) else { return \
      FsmonitorOverride::Disabled; };" };
  { source = "git-utils/src/fsmonitor.rs"; line = 114; end_line = 116;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(build_options) = runner.run_probe(&[\"version\", \
      \"--build-options\"]).await else { return \
      FsmonitorOverride::Disabled; };" };
  { source = "git-utils/src/info.rs"; line = 101; end_line = 107;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(head) = head.filter(|output| output.status.success()) \
      else { return repository_url.map(|url| GitInfo { commit_hash: \
      None, branch: None, repository_url: Some(url), }); };" };
  { source = "git-utils/src/info.rs"; line = 148; end_line = 152;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(output) = run_git_command_with_timeout(&[\"rev-parse\", \
      \"--verify\", \"--quiet\", \"HEAD\"], cwd).await else { return \
      GitHeadState::Unavailable; };" };
  { source = "git-utils/src/info.rs"; line = 282; end_line = 284;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(out) = run_git_command_with_timeout(&[\"rev-parse\", \
      \"--git-dir\"], cwd).await else { return Vec::new(); };" };
  { source = "git-utils/src/info.rs"; line = 298; end_line = 300;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(log_out) = run_git_command_with_timeout(&arg_refs, \
      cwd).await else { return Vec::new(); };" };
  { source = "git-utils/src/info.rs"; line = 595; end_line = 602;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(verify_output) = \
      run_git_command_with_timeout(&[\"rev-parse\", \"--verify\", \
      \"--quiet\", &remote_ref], cwd) .await else { return None; };" };
  { source = "git-utils/src/info.rs"; line = 606; end_line = 609;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Ok(sha) = String::from_utf8(verify_output.stdout) else { \
      return None; };" };
  { source = "git-utils/src/info.rs"; line = 653; end_line = 655;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Ok(distance_str) = String::from_utf8(count_output.stdout) \
      else { return None; };" };
  { source = "git-utils/src/info.rs"; line = 656; end_line = 658;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(distance) = distance_str.trim().parse::<usize>() else { \
      return None; };" };
  { source = "git-utils/src/info.rs"; line = 668; end_line = 672;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((maybe_remote_sha, distance)) = \
      branch_remote_and_distance(cwd, branch, remotes).await else { \
      continue; };" };
  { source = "git-utils/src/info.rs"; line = 673; end_line = 676;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(remote_sha) = maybe_remote_sha else { continue; };" };
  { source = "git-utils/src/trust.rs"; line = 131; end_line = 137;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(metadata) = fs .get_metadata(&dot_git.uri(), \
      Default::default(), /*sandbox*/ None) .await else { base = \
      candidate.parent()?; continue; };" };
  { source = "git-utils/src/worktree.rs"; line = 117; end_line = 119;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(git_dir) = canonicalize_native(entry.path()) else { \
      continue; };" };
  { source = "git-utils/src/worktree.rs"; line = 123; end_line = 125;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(git_file) = read_git_path(&git_dir.join(\"gitdir\"), \
      &git_dir, \"\") else { continue; };" };
  { source = "git-utils/src/worktree.rs"; line = 129; end_line = 131;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(checkout_root) = git_file.parent() else { continue; };" };
  { source = "git-utils/src/worktree.rs"; line = 144; end_line = 146;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(checkout_root) = canonicalize_native(checkout_root) \
      else { return; };" };
  { source = "git-utils/src/worktree.rs"; line = 147; end_line = 149;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(candidate) = \
      canonicalize_native(checkout_root.join(&identity.relative_cwd)) \
      else { return; };" };
  { source = "git-utils/src/worktree.rs"; line = 153; end_line = 155;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(candidate_identity) = repository_identity(&candidate) \
      else { return; };" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 72; end_line = 74;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(parser_process) = parser_processes.get_mut(&parser_key) \
      else { return PowershellParseOutcome::Failed; };" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 283; end_line = 285;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(mut parser) = spawn_parser() else { return; };" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 308; end_line = 310;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(mut parser) = spawn_parser() else { return; };" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 320; end_line = 322;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(mut parser) = spawn_parser() else { return; };" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 332; end_line = 334;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(mut parser) = spawn_parser() else { return; };" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 344; end_line = 346;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(mut parser) = spawn_parser() else { return; };" };
  { source = "shell-command/src/command_safety/powershell_parser.rs"; line = 356; end_line = 358;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(mut parser) = spawn_parser() else { return; };" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 226; end_line = 228;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(ch) = script[index..].chars().next() else { return \
      false; };" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 298; end_line = 300;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(end) = script[next..].find(\"#>\") else { return false; \
      };" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 23; end_line = 25;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((exe, rest)) = command.split_first() else { return \
      false; };" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 29; end_line = 31;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(parsed) = parse_powershell_invocation(rest) else { \
      return false; };" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 159; end_line = 161;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((exe, rest)) = command.split_first() else { return \
      false; };" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 162; end_line = 164;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(base) = executable_basename(exe) else { return false; \
      };" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 200; end_line = 202;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(cmd) = segment.first() else { return false; };" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 226; end_line = 228;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((exe, rest)) = command.split_first() else { return \
      false; };" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 229; end_line = 231;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(base) = executable_basename(exe) else { return false; \
      };" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 397; end_line = 399;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(url) = Url::parse(candidate) else { return false; };" };
  { source = "shell-command/src/parse_command.rs"; line = 2251; end_line = 2253;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((head, tail)) = tokens.split_first() else { return \
      false; };" };
  { source = "shell-command/src/parse_command.rs"; line = 2285; end_line = 2287;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(short_options) = token.strip_prefix('-') else { \
      continue; };" };
  { source = "shell-command/src/powershell.rs"; line = 16; end_line = 18;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some((_, script)) = extract_powershell_command(command) else \
      { return command.to_vec(); };" };
  { source = "shell-command/src/powershell.rs"; line = 133; end_line = 135;
    kind = "Ok"; context = "block-head"; terminator = "semicolon";
    text = "let Ok(resolved_path) = which::which(candidate) else { continue; \
      };" };
  { source = "shell-command/src/powershell.rs"; line = 141; end_line = 143;
    kind = "Ok"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Ok(abs_path) = \
      AbsolutePathBuf::from_absolute_path(resolved_path) else { \
      continue; };" };
  { source = "shell-command/src/shell_detect.rs"; line = 384; end_line = 386;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(Component::Prefix(prefix)) = path.components().next() \
      else { return false; };" };
  { source = "shell-command/src/shell_detect.rs"; line = 401; end_line = 403;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(file) = std::fs::File::open(path) else { return false; };" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 343; end_line = 345;
    kind = "Ok"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Ok(key) = std::str::from_utf8(&entry[..equals]) else { \
      continue; };" };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 127; end_line = 133;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some((index, credential_key, dummy)) = next_credential else \
      { assignment .parts \
      .push(ValuePart::Literal(remaining.to_string())); \
      normalized.push_str(remaining); break; };" };
  { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 264; end_line = 279;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some((elements, normalized)) = array .values .iter() \
      .map(|bytes| { let mut text = \
      String::from_utf8(bytes.clone()).ok()?; if !virtualize_text(&mut \
      text) { return None; } credential_alias_assignment(&text, \
      &credential_keys) }) .collect::<Option<Vec<_>>>() .map(|values| \
      values.into_iter().unzip::<_, _, Vec<_>, Vec<_>>()) else { \
      invalid_export = true; return Some(Export::Captured(line)); };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 563; end_line = 569;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(escape) = chars.next() else { if shell_type == \
      ShellType::Zsh { return None; } decoded.push(b'\\\\'); break; };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 581; end_line = 587;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(character) = chars.next() else { decoded.push(b'\\\\'); \
      if quoting != Quoting::LegacyBash { decoded.push(b'c'); } break; \
      };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 630; end_line = 632;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(digit) = chars.peek().and_then(|next| \
      next.to_digit(radix)) else { break; };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 645; end_line = 665;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(character) = char::from_u32(value) else { if shell_type \
      == ShellType::Zsh { return None; } let length = match value { \
      0..=0xffff => 3, 0x10000..=0x1fffff => 4, 0x200000..=0x3ffffff \
      => 5, 0x4000000..=0x7fffffff => 6, _ => continue, }; let mut \
      bytes = [0; 6]; for index in (1..length).rev() { bytes[index] = \
      0x80 | (value & 0x3f) as u8; value >>= 6; } bytes[0] = (0xff << \
      (8 - length)) | value as u8; \
      decoded.extend_from_slice(&bytes[..length]); continue; };" };
  { source = "shell-command/src/shell_snapshot_restore.rs"; line = 73; end_line = 75;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(first) = chars.next() else { return false; };" };
  { source = "tools/src/catalog_tool_message.rs"; line = 13; end_line = 15;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(messages) = messages else { return tool; };" };
  { source = "tools/src/code_mode.rs"; line = 21; end_line = 26;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(node) = schema .pointer_mut(hint.path.as_str()) \
      .and_then(JsonValue::as_object_mut) else { continue; };" };
  { source = "tools/src/code_mode.rs"; line = 49; end_line = 53;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(description) = \
      augmented_description_for_spec(&ToolSpec::Function(tool.clone()), \
      schema_options) else { return ToolSpec::Function(tool); };" };
  { source = "tools/src/code_mode.rs"; line = 58; end_line = 62;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(description) = \
      augmented_description_for_spec(&ToolSpec::Freeform(tool.clone()), \
      schema_options) else { return ToolSpec::Freeform(tool); };" };
  { source = "tools/src/functions_namespace_function_prefixes.rs"; line = 20; end_line = 22;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(prefixes) = prefixes.filter(|prefixes| \
      !prefixes.is_empty()) else { return Self::default(); };" };
  { source = "tools/src/functions_namespace_function_prefixes.rs"; line = 28; end_line = 30;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(prefix) = prefixes.get(tool.name.as_str()) else { \
      continue; };" };
  { source = "tools/src/indirect_namespace_prefixes.rs"; line = 114; end_line = 116;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(prefix) = self.flat_prefix(&tool.tool_name) else { \
      continue; };" };
  { source = "tools/src/json_schema.rs"; line = 39; end_line = 41;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(schema) = original.as_object() else { return true; };" };
  { source = "tools/src/json_schema.rs"; line = 177; end_line = 179;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(table) = map.get_mut(key) else { continue; };" };
  { source = "tools/src/json_schema.rs"; line = 180; end_line = 185;
    kind = "Some"; context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(table) = table.as_object_mut() else { if key != \
      \"properties\" { map.remove(key); } continue; };" };
  { source = "tools/src/json_schema.rs"; line = 301; end_line = 303;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(JsonValue::Object(definitions)) = map.get_mut(table) \
      else { return; };" };
  { source = "tools/src/json_schema.rs"; line = 417; end_line = 419;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(schema_type) = map.get(\"type\") else { return \
      Vec::new(); };" };
  { source = "tools/src/response_history.rs"; line = 18; end_line = 21;
    kind = "Some"; context = "after-close-brace"; terminator = "semicolon";
    text = "let Some(latest_user_idx) = \
      items.iter().rposition(ResponseItem::is_user_message) else { \
      items.clear(); return; };" };
  { source = "tools/src/tool_search.rs"; line = 43; end_line = 45;
    kind = "Some"; context = "block-head"; terminator = "semicolon";
    text = "let Some(output) = \
      normalize_search_spec(self.spec.as_ref().clone()) else { \
      unreachable!(\"search entries contain only loadable tools\"); };" }
]
