(* Completeness deepening round 42 (2026-12-25, tools
   line): body-level let conditional/block bindings
   [let <pattern> = if <condition> { .. } else
   { .. };] and [let <pattern> = { .. };]
   (514 occurrences over 17 of the 18 owning crates;
   see codex_body_let_conditional_semantics for the
   census definition, the 64,250 primary-lens total
   and the shared semantic core).  This module bodies
   the remaining-crates share: 132 occurrences
   (test-file 33; shell-command 36, code-mode-runtime 31, git-utils 15, code-mode-host 13, ext/goal 9, code-mode-protocol 8, code-mode 7, file-watcher 4, apply-patch 3, exec-server-protocol 2, file-search 2, execpolicy 1, file-system 1) semantic 1:1, each
   occurrence a record of source, line, end_line, kind
   (right-hand side head: [if]/[block]), pattern_kind
   ([ident]/[ident-mut]/[ident-typed]/[tuple]/
   [struct]), context (what immediately precedes the
   binding), terminator (what follows the conditional/
   block: [semicolon]/[method-chain]/[try-semicolon])
   and binding text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  ococ overlap: none (OCaml [let .. = if ..
   then .. else ..] has no branch braces, its block
   form is [begin .. end], and it has no [if let]
   condition); registered only, no replacement. *)

open Codex_body_let_conditional_semantics

let bodied_occurrences = 132

let all_occurrences : let_conditional list = [

  { source = "apply-patch/src/lib.rs"; line = 413; end_line = 420;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let error = if let Some(io) = \
      error.downcast_ref::<std::io::Error>() { \
      ApplyPatchError::from(io) } else { \
      ApplyPatchError::IoError(IoError { context: msg, source: \
      std::io::Error::other(error), }) };" };
  { source = "apply-patch/src/parser.rs"; line = 142; end_line = 146;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let mode = if PARSE_IN_STRICT_MODE { ParseMode::Strict } else \
      { ParseMode::Lenient };" };
  { source = "apply-patch/src/seek_sequence.rs"; line = 29; end_line = 34;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let search_start = if eof && lines.len() >= pattern.len() { \
      let eof_start = lines.len() - pattern.len(); \
      eof_start.max(start) } else { start };" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 61; end_line = 71;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let abandoned = { let mut state = \
      session.state.lock().unwrap_or_else(PoisonError::into_inner); \
      state .subscriptions .retain(|subscription| subscription.id \
      != id); state .pending_invocations .extract_if(|_, \
      invocation| invocation.subscription_id == id) .map(|(_, \
      invocation)| invocation) .collect::<Vec<_>>() };" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 106; end_line = 128;
    kind = "block"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (sequence, traceparent, subscriptions) = { let state = \
      self.state.lock().unwrap_or_else(PoisonError::into_inner); \
      let Some(execution) = state.cells.get(&cell_id) else { return \
      Err(\"code-mode cell closed before dispatching its tool \
      call\".to_string()); }; let sequence = \
      execution.tool_call_sequence.checked_add(1).ok_or_else(|| { \
      \"code-mode execution tool-call sequence was \
      exhausted\".to_string() })?; let count = \
      state.subscriptions.len(); let subscriptions = (0..count) \
      .map(|offset| &state.subscriptions[(state.next_subscription + \
      offset) % count]) .filter(|subscription| { \
      subscription.filters.is_empty() || \
      subscription.filters.iter().any(|filter| { \
      ToolName::new(filter.namespace.clone(), filter.name.clone()) \
      .with_default_namespace() == canonical_tool_name }) }) \
      .map(|subscription| (subscription.id, \
      subscription.sender.clone())) .collect::<Vec<_>>(); \
      (sequence, execution.traceparent.clone(), subscriptions) };" };
  { source = "code-mode-host/src/grpc/routing.rs"; line = 220; end_line = 231;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let response = { let mut state = \
      self.state.lock().unwrap_or_else(PoisonError::into_inner); \
      match state.pending_invocations.remove(&invocation_id) { \
      Some(invocation) => Some(invocation.response), None if \
      state.seen_invocations.contains(&invocation_id) => None, None \
      => { return Err(Status::not_found(format!( \"unknown \
      code-mode tool invocation {invocation_id}\" ))); } } };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 662; end_line = 690;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let response = if execution_id == \"failed\" { \
      host.wait(Request::new(proto::WaitRequest { session_id: \
      opened.session_id, cell_id: cell_id.clone(), wait_id: \
      \"wait-after-yield\".to_string(), yield_time_ms: 60_000, \
      max_output_tokens: Some(7), })) .await .expect(\"script \
      failures are completed results, not RPC failures\") \
      .into_inner() } else { assert!(matches!( \
      lease.next().await.unwrap().unwrap().event, \
      Some(proto::session_event::Event::Notification( \
      proto::Notification { text, .. } )) if text == \"ready to \
      terminate\" )); \
      host.terminate(Request::new(proto::TerminateRequest { \
      session_id: opened.session_id, cell_id: cell_id.clone(), \
      max_output_tokens: Some(7), })) .await .expect(\"terminate \
      with an independent output budget\") .into_inner() };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 694; end_line = 714;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected_text = if execution_id == \"failed\" { let \
      Some(proto::execution_outcome::Outcome::Completed(proto::ExecutionCompleted \
      { error_text: Some(diagnostic), })) = &last.outcome else { \
      panic!( \"expected completed failure with a diagnostic, got \
      {:?}\", last.outcome ); }; assert_eq!(diagnostic, \
      &\"0123456789\".repeat(8)); \"Warning: truncated output \
      (original token count: 24)\\nTotal output lines: \
      2\\n\\nScript error:\\n…17 tokens truncated…67890123456789\" \
      } else { assert_eq!( last.outcome, \
      Some(proto::execution_outcome::Outcome::Terminated( \
      proto::ExecutionTerminated {} )) ); \"Warning: truncated \
      output (original token count: 20)\\nTotal output lines: \
      1\\n\\n01234567890123…13 tokens truncated…67890123456789\" };" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 190; end_line = 200;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let session = { let mut sessions = \
      self.sessions.lock().unwrap_or_else(PoisonError::into_inner); \
      if sessions .get(&id) .is_some_and(|session| \
      Arc::ptr_eq(session, expected)) { sessions.remove(&id) } else \
      { None } };" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 358; end_line = 367;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let cell_id = { let mut state = \
      self.state.lock().unwrap_or_else(PoisonError::into_inner); \
      state.pending_executions.remove(execution_id); \
      state.execution_yields.remove(execution_id); state .cells \
      .iter() .find(|(_, execution)| execution.execution_id == \
      execution_id) .map(|(cell_id, _)| cell_id.clone()) };" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 406; end_line = 419;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let execution = { let mut state = \
      self.state.lock().unwrap_or_else(PoisonError::into_inner); \
      match state.cells.remove(cell_id) { Some(execution) => \
      Some(execution), None if state.pending_closures.len() < \
      MAX_ACTIVE_CELLS => { \
      state.pending_closures.insert(cell_id.to_string()); None } \
      None => { self.closed.cancel(); None } } };" };
  { source = "code-mode-host/src/grpc/waits.rs"; line = 118; end_line = 128;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let active = { let mut state = \
      self.state.lock().unwrap_or_else(PoisonError::into_inner); if \
      let Some(wait) = state.waits.get(id) { \
      Some((wait.cancellation.clone(), wait.retired.clone())) } \
      else { if !state.seen_waits.contains(id) { \
      state.cancelled_waits.remember(id.to_string()); } None } };" };
  { source = "code-mode-host/src/main.rs"; line = 42; end_line = 46;
    kind = "if"; pattern_kind = "ident-mut"; context = "block-head";
    terminator = "semicolon";
    text = "let mut trace_transport = if let Some(trace_listen) = \
      cli.otel_trace_listen.as_deref() { \
      Some(TraceWebSocket::start(trace_listen).await?) } else { \
      None };" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 177; end_line = 201;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let token = if opening { assert_eq!( route, None, \"a new \
      admission must not inherit any session's route\" ); match \
      admissions.fetch_add(1, Ordering::SeqCst) { 0 => { let mut \
      response = \
      tonic::Status::resource_exhausted(\"full\").into_http::<Body>(); \
      response .headers_mut() .insert(\"x-code-mode-route\", \
      \"rejected\".parse().unwrap()); return response; } 1 => \
      \"a\", _ => \"b\", } } else { route .expect(\"every session \
      RPC needs its routing token\") .to_str() .unwrap() };" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 273; end_line = 277;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let host = if opens.fetch_add(1, Ordering::SeqCst) == 0 { \
      initial_host } else { replacement_host };" };
  { source = "code-mode-host/tests/support/host.rs"; line = 39; end_line = 43;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected_scheme = if listen_url.starts_with(\"grpc://\") \
      { \"http\" } else { \"ws\" };" };
  { source = "code-mode-protocol/src/description.rs"; line = 455; end_line = 462;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let description = if nested_description.is_empty() { \
      render_tool_heading(&global_name, name) } else { format!( \
      \"{}\\n{nested_description}\", \
      render_tool_heading(&global_name, name) ) };" };
  { source = "code-mode-protocol/src/description.rs"; line = 511; end_line = 515;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let is_valid = if index == 0 { ch == '_' || ch == '$' || \
      ch.is_ascii_alphabetic() } else { ch == '_' || ch == '$' || \
      ch.is_ascii_alphanumeric() };" };
  { source = "code-mode-protocol/src/description.rs"; line = 647; end_line = 662;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let output_type = if let Some(structured_content_schema) = \
      mcp_structured_content_schema(definition.output_schema.as_ref()) \
      { let structured_content_type = \
      render_output_type(structured_content_schema); if \
      structured_content_type == \"unknown\" { \
      \"CallToolResult\".to_string() } else { \
      format!(\"CallToolResult<{structured_content_type}>\") } } \
      else { definition .output_schema .as_ref() \
      .map(render_output_type) .unwrap_or_else(|| \
      \"unknown\".to_string()) };" };
  { source = "code-mode-protocol/src/description.rs"; line = 1341; end_line = 1346;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let enabled_tools = if code_mode_only && discovery == \
      DeferredToolDiscovery::RankedSearch { \
      std::slice::from_ref(&search_tool) } else { &[] };" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 207; end_line = 219;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let variants = if let Some((_, variant)) = \
      distributed_union.filter(|(k, _)| *k == key) { if \
      is_plain_schema_type(variant) { continue; } \
      std::slice::from_ref(variant) } else if let Some(variants) = \
      map.get(key).and_then(JsonValue::as_array) { \
      variants.as_slice() } else { continue; };" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 313; end_line = 352;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "method-chain";
    text = "let referenced_type = if self.nested_schema_resource_depth > \
      0 { None } else { map.get(\"$ref\") \
      .and_then(JsonValue::as_str) .and_then(local_json_pointer) \
      .and_then(|pointer| { let active_expansions = self \
      .active_local_ref_expansions .get(&pointer) .copied() \
      .unwrap_or_default(); if active_expansions >= \
      MAX_LOCAL_REF_EXPANSIONS_PER_PATH { return \
      Some(TypeExpression::unknown()); } if \
      self.remaining_local_ref_expansions == 0 { return \
      Some(TypeExpression::unknown()); } let root = self.root; let \
      target = if pointer.is_empty() { Some(root) } else { \
      root.pointer(&pointer) }?; \
      self.remaining_local_ref_expansions -= 1; \
      self.active_local_ref_expansions .insert(pointer.clone(), \
      active_expansions + 1); let rendered = \
      self.render_in_context(target, context); if active_expansions \
      == 0 { self.active_local_ref_expansions.remove(&pointer); } \
      else { self.active_local_ref_expansions .insert(pointer, \
      active_expansions); } Some(rendered) }) } \
      .unwrap_or_else(TypeExpression::unknown);" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 333; end_line = 337;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "try-semicolon";
    text = "let target = if pointer.is_empty() { Some(root) } else { \
      root.pointer(&pointer) }?;" };
  { source = "code-mode-protocol/src/json_schema_types.rs"; line = 470; end_line = 474;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let optional = if required.iter().any(|required_name| \
      required_name == &name) { \"\" } else { \"?\" };" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 189; end_line = 213;
    kind = "block"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (termination, capacity) = { let \
      RuntimeEventSender::Bounded(tx) = &harness.event_tx else { \
      panic!(\"server runtime must use a bounded sender\"); }; for \
      _ in 0..tx.max_capacity() { \
      tx.try_send(RuntimeEvent::ContentItem(OutputItem::InputText { \
      text: \"queued\".to_string(), })) .unwrap(); } let mut send = \
      std::pin::pin!(tx.send(RuntimeEvent::ContentItem(OutputItem::InputText \
      { text: \"blocked\".to_string(), }))); \
      assert!(futures::poll!(send.as_mut()).is_pending()); let \
      termination = harness.handle.terminate(); \
      tokio::time::timeout(Duration::from_secs(1), send) .await \
      .expect(\"termination must release the registered sender\") \
      .expect(\"actor must drain the blocked item\"); (termination, \
      tx.max_capacity()) };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 137; end_line = 137;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let start = if i == 0 { text.front_offset } else { 0 };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 395; end_line = 404;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let split_suffix = if matches!(self.tail.front(), \
      Some(RetainedItem::Partial(text)) if text.continues_prefix) { \
      if self.head.len() + self.tail.len() - self.adjacent_gaps <= \
      MAX_OUTPUT_ITEMS + 1 { return; } Some(self.advance_front()) } \
      else { None };" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 66; end_line = 83;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let formatted = if gaps .iter() .any(|gap| \
      gap.omitted.image_items > 0 || gap.omitted.audio_items > 0) { \
      mixed_output_at_token_boundaries( content, max_tokens, \
      estimate_tool_audio_tokens_without_cache, &mut boundaries, ) \
      } else { formatted_output_at_token_boundaries( content, \
      max_tokens, estimate_tool_audio_tokens_without_cache, &mut \
      boundaries, ) };" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 125; end_line = 132;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let position = if text_offset != 0 && let \
      Some(OutputItem::InputText { text }) = \
      formatted.get(item_index) && text_offset == text.len() { \
      (item_index + 1, 0) } else { (item_index, text_offset) };" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 150; end_line = 156;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let scope = if notice_count == notices.len() { notices[0] = \
      (summary_position, total); notice_count = 1; \"across this \
      observation, \" } else { \"\" };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 27; end_line = 31;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let input = if args.length() == 0 { Ok(None) } else { \
      v8_value_to_json(scope, args.get(0)) };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 40; end_line = 54;
    kind = "block"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (tool_name, tool_kind) = { let Some(state) = \
      scope.get_slot::<RuntimeState>() else { \
      throw_type_error(scope, \"runtime state unavailable\"); \
      return; }; if state.exit_requested { return; } let Some(tool) \
      = state.enabled_tools.get(tool_index) else { \
      throw_type_error(scope, \"tool callback data is out of \
      range\"); return; }; (tool.tool_name.clone(), tool.kind) };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 85; end_line = 89;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let value = if args.length() == 0 { \
      v8::undefined(scope).into() } else { args.get(0) };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 119; end_line = 123;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let value = if args.length() == 0 { \
      v8::undefined(scope).into() } else { args.get(0) };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 137; end_line = 141;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let value = if args.length() == 0 { \
      v8::undefined(scope).into() } else { args.get(0) };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 166; end_line = 170;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let value = if args.length() == 0 { \
      v8::undefined(scope).into() } else { args.get(0) };" };
  { source = "code-mode-runtime/src/runtime/callbacks.rs"; line = 287; end_line = 291;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let value = if args.length() == 0 { \
      v8::undefined(scope).into() } else { args.get(0) };" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 74; end_line = 90;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let enabled = { let state = scope \
      .get_slot::<super::RuntimeState>() .ok_or_else(|| \"code-mode \
      catalog is unavailable\".to_string())?; let mut matches = \
      state .enabled_tools .iter() .filter(|tool| tool.global_name \
      == preload.tool); let candidate = matches.next(); if \
      matches.next().is_some() { return Err(format!(\"ambiguous \
      binding: {label}\")); } candidate.is_some_and(|tool| { \
      tool.tool_name.name == preload.tool_name && \
      tool.tool_name.namespace.as_deref() == preload.tool_namespace \
      }) };" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 127; end_line = 131;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let value = if key.to_rust_string_lossy(scope) == \"tools\" { \
      build_tools_object(scope, &tools).map(Into::into) } else { \
      build_all_tools_value(scope, &tools) };" };
  { source = "code-mode-runtime/src/runtime/globals.rs"; line = 180; end_line = 206;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "method-chain";
    text = "let description = if let (Some(namespace), Some(guidance)) = \
      ( tool.tool_name.namespace.as_deref(), \
      tool.namespace_instructions.as_deref(), ) { let shared = \
      *instructions .entry(namespace) .or_insert_with(|| \
      v8::String::new(scope, &format!(\"\\n\\n{guidance}\"))); let \
      (text, declaration) = \
      codex_code_mode_protocol::split_tool_declaration( \
      &tool.description, tool.signature.as_deref(), ); let text = \
      v8::String::new(scope, text) .ok_or_else(|| \"failed to \
      allocate ALL_TOOLS description\".to_string())?; let shared = \
      shared.ok_or_else(|| \"failed to allocate namespace \
      instructions\".to_string())?; let combined = \
      v8::String::concat(scope, text, shared) .ok_or_else(|| \
      \"failed to append namespace instructions\".to_string())?; if \
      declaration.is_empty() { Some(combined) } else { \
      v8::String::new(scope, declaration) .and_then(|suffix| \
      v8::String::concat(scope, combined, suffix)) } } else { \
      v8::String::new(scope, &tool.description) } .ok_or_else(|| \
      \"failed to allocate ALL_TOOLS description\".to_string())?;" };
  { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 55; end_line = 61;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "method-chain";
    text = "let resolver = { let state = scope \
      .get_slot_mut::<RuntimeState>() .ok_or_else(|| \"runtime \
      state unavailable\".to_string())?; \
      state.pending_tool_calls.remove(id) } .ok_or_else(|| \
      format!(\"unknown tool call `{id}`\"))?;" };
  { source = "code-mode-runtime/src/runtime/module_loader_tests.rs"; line = 39; end_line = 50;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let promise = { v8::scope!(let scope, scope); let resolver = \
      v8::PromiseResolver::new(scope).expect(\"create tool \
      promise\"); let promise = resolver.get_promise(scope); let \
      resolver = v8::Global::new(scope, resolver); scope \
      .get_slot_mut::<RuntimeState>() .expect(\"runtime state\") \
      .pending_tool_calls .insert(\"tool\".to_string(), resolver); \
      v8::Global::new(scope, promise) };" };
  { source = "code-mode-runtime/src/runtime/module_loader_tests.rs"; line = 57; end_line = 65;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let weak_result = { v8::scope!(let scope, scope); let promise \
      = v8::Local::new(scope, &promise); \
      assert_eq!(promise.state(), v8::PromiseState::Fulfilled); let \
      result = promise.result(scope); \
      assert!(super::super::mcp_result::can_omit_fallback(scope, \
      result)); assert_eq!(v8_value_to_json(scope, result), \
      Ok(Some(response))); v8::Weak::new(scope, result) };" };
  { source = "code-mode-runtime/src/runtime/timers.rs"; line = 80; end_line = 85;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let callback = { let state = scope \
      .get_slot_mut::<RuntimeState>() .ok_or_else(|| \"runtime \
      state unavailable\".to_string())?; \
      state.pending_timeouts.remove(&timeout_id) };" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 74; end_line = 92;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (image_url, mcp_detail) = if value.is_string() { \
      (value.to_rust_string_lossy(scope), None) } else if \
      value.is_object() && !value.is_array() { let object = \
      v8::Local::<v8::Object>::try_from(value) .map_err(|_| \
      IMAGE_HELPER_EXPECTS_MESSAGE.to_string())?; if let \
      Some((image_url, detail)) = parse_non_mcp_output_image(scope, \
      object)? { explicit_detail = explicit_detail.or(detail); \
      (image_url, None) } else { let OutputItem::InputImage { \
      image_url, detail } = parse_mcp_media_block(scope, value, \
      \"image\", IMAGE_HELPER_EXPECTS_MESSAGE)? else { return \
      Err(IMAGE_HELPER_EXPECTS_MESSAGE.to_string()); }; (image_url, \
      detail) } } else { return \
      Err(IMAGE_HELPER_EXPECTS_MESSAGE.to_string()); };" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 107; end_line = 113;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let detail = if let Some(mut detail) = explicit_detail { \
      detail.make_ascii_lowercase(); \
      serde_json::from_value::<ImageDetail>(JsonValue::String(detail)) \
      .map_err(|_| \"image detail must be one of: auto, low, high, \
      original\".to_string())? } else { \
      mcp_detail.unwrap_or(DEFAULT_IMAGE_DETAIL) };" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 206; end_line = 218;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let audio_url = if value.is_string() { \
      value.to_rust_string_lossy(scope) } else if value.is_object() \
      && !value.is_array() { let object = \
      v8::Local::<v8::Object>::try_from(value) .map_err(|_| \
      AUDIO_HELPER_EXPECTS_MESSAGE.to_string())?; if let \
      Some(audio_url) = parse_non_mcp_output_audio(scope, object)? \
      { audio_url } else { return parse_mcp_media_block(scope, \
      value, \"audio\", AUDIO_HELPER_EXPECTS_MESSAGE); } } else { \
      return Err(AUDIO_HELPER_EXPECTS_MESSAGE.to_string()); };" };
  { source = "code-mode-runtime/src/service.rs"; line = 132; end_line = 136;
    kind = "if"; pattern_kind = "ident-typed"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let mut tools: runtime::ToolCatalog = if revision.is_some() \
      && !tools.is_empty() { \
      EnabledToolMetadata::shared_catalog(tools).into() } else { \
      tools.into_iter().map(Arc::new).collect() };" };
  { source = "code-mode-runtime/src/service.rs"; line = 360; end_line = 364;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let timeout = if yield_time >= MIN_YIELD_TIME_FOR_GRACE { \
      yield_time.saturating_add(YIELD_GRACE_PERIOD) } else { \
      yield_time };" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 74; end_line = 80;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = if omitted { \
      FunctionCallOutputContentItem::InputText { text: \
      SHORT_AUDIO_OMISSION_TEXT.to_string(), } } else { \
      FunctionCallOutputContentItem::InputAudio { audio_url } };" };
  { source = "code-mode-runtime/src/ui/engine.rs"; line = 30; end_line = 64;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let context = { v8::scope!(let scope, &mut isolate); let \
      context = v8::Context::new(scope, Default::default()); \
      context.set_allow_generation_from_strings(false); let scope = \
      &mut v8::ContextScope::new(scope, context); let global = \
      context.global(scope); for name in [ \"console\", \
      \"ArrayBuffer\", \"SharedArrayBuffer\", \"Atomics\", \
      \"WebAssembly\", \"DataView\", \"Int8Array\", \"Uint8Array\", \
      \"Uint8ClampedArray\", \"Int16Array\", \"Uint16Array\", \
      \"Int32Array\", \"Uint32Array\", \"Float16Array\", \
      \"Float32Array\", \"Float64Array\", \"BigInt64Array\", \
      \"BigUint64Array\", ] { let key = v8::String::new(scope, \
      name) .ok_or_else(|| io::Error::other(\"V8 allocation \
      failed\"))?; if global.delete(scope, key.into()) != \
      Some(true) { return Err(io::Error::other(\"failed to restrict \
      UI globals\")); } } v8::Global::new(scope, context) };" };
  { source = "code-mode-runtime/src/ui/failures.rs"; line = 52; end_line = 60;
    kind = "block"; pattern_kind = "tuple"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let (rejected, overflowed) = { let state = scope \
      .get_slot_mut::<Failures>() \
      .ok_or(ErrorCode::ExecutionFailed)?; ( std::mem::take(&mut \
      state.rejected), std::mem::take(&mut state.overflowed), ) };" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 139; end_line = 143;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let permit = if matches!(packet.message, HostMessage::Close) \
      { None } else { \
      Arc::clone(&instance.input_slots).try_acquire_owned().ok() };" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 144; end_line = 156;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let command = if let Some(permit) = permit { Command::Turn { \
      packet, instance, _permit: permit, } } else { if \
      instance.closed.swap(true, Ordering::AcqRel) { return Ok(()); \
      } observer.cancel(instance.id); Command::Close(instance) };" };
  { source = "code-mode-runtime/src/ui/workers.rs"; line = 234; end_line = 238;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let error = if instance.closed.swap(true, Ordering::AcqRel) { \
      None } else { error };" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 501; end_line = 509;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let cells = { let mut state = \
      self.state.lock().unwrap_or_else(PoisonError::into_inner); if \
      failure.is_some() && \
      self.shutdown_requested.load(Ordering::Acquire) { return; } \
      state.close(failure) };" };
  { source = "code-mode/src/grpc_session/mod.rs"; line = 540; end_line = 553;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let result = if let Ok(mut client) = self.client() { \
      deadline::request( self, \"session shutdown\", \
      Duration::ZERO, \
      client.close_session(self.request(grpc::CloseSessionRequest { \
      session_id: self.id.clone(), })), ) .await .map(|_| ()) } \
      else { Ok(()) };" };
  { source = "code-mode/src/grpc_session/operations.rs"; line = 308; end_line = 335;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let slot = { let mut slots = self .wait_slots .lock() \
      .unwrap_or_else(PoisonError::into_inner); slots.retain(|_, \
      slot| slot.strong_count() != 0); let slot = match slots \
      .get(&request.cell_id) .and_then(std::sync::Weak::upgrade) { \
      Some(slot) => slot, None => { let slot = Arc::new(WaitSlot { \
      lock: Arc::new(tokio::sync::Mutex::new(())), active: \
      AtomicBool::new(false), }); \
      slots.insert(request.cell_id.clone(), Arc::downgrade(&slot)); \
      slot } }; if slot.active.swap(true, Ordering::AcqRel) { \
      return Err(format!( \"exec cell {} already has an active \
      observer\", request.cell_id )); } slot };" };
  { source = "code-mode/src/grpc_session/reconnect.rs"; line = 211; end_line = 221;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let published = { let mut current = \
      self.binding.lock().unwrap_or_else(PoisonError::into_inner); \
      if self.shutdown_requested.is_cancelled() { false } else { \
      *current = Some(binding.clone()); self.output_truncation \
      .get_or_init(|| binding.session.output_truncation()); true } \
      };" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 86; end_line = 161;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let client = if endpoint.starts_with(\"unix:\") { let channel \
      = Endpoint::from_shared(endpoint.clone()) .map_err(|error| \
      format!(\"invalid gRPC code-mode Unix socket endpoint: \
      {error}\"))? .connect_lazy(); let transport = \
      channel.map_err(|error| Status::from_error(Box::new(error))); \
      CodeModeHostClient::new(BoxCloneSyncService::new(transport)) \
      } else { let target = reqwest::Url::parse(endpoint) \
      .map_err(|error| format!(\"invalid gRPC code-mode host URL: \
      {error}\"))?; if !matches!(target.scheme(), \"http\" | \
      \"https\") { return Err(\"gRPC code-mode host URL must use \
      http or https\".to_string()); } if \
      !target.username().is_empty() || target.password().is_some() \
      { return Err(\"gRPC code-mode host URL must not include \
      credentials\".to_string()); } if target.path() != \"/\" || \
      target.query().is_some() || target.fragment().is_some() { \
      return Err( \"gRPC code-mode host URL must not include a \
      path, query, or fragment\" .to_string(), ); } let origin: Uri \
      = endpoint .parse() .map_err(|error| format!(\"invalid gRPC \
      code-mode host origin: {error}\"))?; let client = \
      codex_http_client::RouteAwareClientPool::with_builder( \
      bound_factory.clone(), ClientRouteClass::Other, \
      codex_http_client::HttpClientBuilder::new() \
      .without_request_logging() .without_pool_idle_timeout() \
      .http2_prior_knowledge() .without_redirects(), ); let \
      transport = service_fn(move |request: Request<Body>| { let \
      client = client.clone(); async move { let kind = \
      request.extensions().get::<GrpcCallKind>().copied(); let \
      request = request.map(|body| \
      reqwest::Body::wrap_stream(body.into_data_stream())); let \
      request = reqwest::Request::try_from(request) \
      .map_err(|error| \
      Status::invalid_argument(error.to_string()))?; let response = \
      client .execute(request) .await .map_err(|error| { let mut \
      status = if matches!( &error, \
      codex_http_client::HttpError::Request(error) if \
      error.is_connect() || error.is_request() ) { \
      Status::unavailable(error.to_string()) } else { \
      Status::unknown(error.to_string()) }; \
      status.set_source(Arc::new(error)); status })? \
      .into_http_response(); if kind == \
      Some(GrpcCallKind::Admission) && response.status() == \
      StatusCode::SERVICE_UNAVAILABLE { return \
      Ok(response.map(|body| { Body::new(body.map_frame(|frame| \
      frame.map_data(|_| Bytes::new()))) })); } Ok::<_, \
      Status>(response.map(Body::new)) } }); \
      CodeModeHostClient::with_origin(BoxCloneSyncService::new(transport), \
      origin) };" };
  { source = "code-mode/src/grpc_session/transport.rs"; line = 135; end_line = 143;
    kind = "if"; pattern_kind = "ident-mut"; context = "block-head";
    terminator = "semicolon";
    text = "let mut status = if matches!( &error, \
      codex_http_client::HttpError::Request(error) if \
      error.is_connect() || error.is_request() ) { \
      Status::unavailable(error.to_string()) } else { \
      Status::unknown(error.to_string()) };" };
  { source = "code-mode/src/tool_catalog.rs"; line = 35; end_line = 48;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let replacement = if \
      cache.tools.as_ref().is_some_and(|cached| { \
      cache.namespace_instructions == *namespace_instructions && \
      cached.len() == tools.len() && \
      cached.iter().map(Arc::as_ref).eq(tools) }) { None } else { \
      cache.revision = cache.revision.checked_add(1)?; cache.tools \
      = None; cache .namespace_instructions \
      .clone_from(namespace_instructions); \
      Some(ToolDefinition::shared_catalog(tools)) };" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 281; end_line = 285;
    kind = "if"; pattern_kind = "ident-typed"; context = "block-head";
    terminator = "semicolon";
    text = "let temporary_directory_env_vars: &[&str] = if cfg!(windows) \
      { &[\"TEMP\", \"TMP\"] } else { &[\"TMPDIR\"] };" };
  { source = "exec-server-protocol/src/protocol.rs"; line = 1829; end_line = 1833;
    kind = "if"; pattern_kind = "ident-typed"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let names: &[&str] = if cfg!(windows) { &[\"TEMP\", \"TMP\"] \
      } else { &[\"TMPDIR\"] };" };
  { source = "execpolicy/tests/basic.rs"; line = 44; end_line = 48;
    kind = "if"; pattern_kind = "ident-mut"; context = "block-head";
    terminator = "semicolon";
    text = "let mut path = if cfg!(windows) { PathBuf::from(r\"C:\\\")\n  \
        } else {\n        PathBuf::from(\"/\")\n    };" };
  { source = "ext/goal/src/accounting.rs"; line = 417; end_line = 422;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let time_delta_seconds = if \
      inner.wall_clock.active_goal_id.as_deref() == \
      Some(expected_goal_id.as_str()) { \
      inner.wall_clock.time_delta_since_last_accounting() } else { \
      0 };" };
  { source = "ext/goal/src/api.rs"; line = 212; end_line = 280;
    kind = "if"; pattern_kind = "tuple"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let (goal, previous_goal) = if let Some(objective) = \
      objective { if let Some(existing_goal) = \
      existing_goal.as_ref() { let previous_goal = \
      PreviousGoalSnapshot::from(existing_goal); state_db \
      .thread_goals() .update_thread_goal( thread_id, \
      codex_state::GoalUpdate { objective: \
      Some(objective.to_string()), status, token_budget, \
      expected_goal_id: Some(existing_goal.goal_id.clone()), }, ) \
      .await .map_err(|err| { \
      GoalServiceError::Internal(format!(\"failed to update thread \
      goal: {err}\")) })? .ok_or_else(|| { \
      GoalServiceError::InvalidRequest(format!( \"cannot update \
      goal for thread {thread_id}: no goal exists\" )) }) \
      .map(|goal| (goal, Some(previous_goal)))? } else { state_db \
      .thread_goals() .replace_thread_goal( thread_id, objective, \
      status.unwrap_or(codex_state::ThreadGoalStatus::Active), \
      token_budget.flatten().or(max_goal_token_budget), ) .await \
      .map_err(|err| { GoalServiceError::Internal(format!(\"failed \
      to replace thread goal: {err}\")) }) .map(|goal| (goal, \
      None))? } } else { let existing_goal = \
      existing_goal.ok_or_else(|| { \
      GoalServiceError::InvalidRequest(format!( \"cannot update \
      goal for thread {thread_id}: no goal exists\" )) })?; let \
      previous_goal = PreviousGoalSnapshot::from(&existing_goal); \
      let expected_goal_id = existing_goal.goal_id.clone(); \
      state_db .thread_goals() .update_thread_goal( thread_id, \
      codex_state::GoalUpdate { objective: None, status, \
      token_budget, expected_goal_id: Some(expected_goal_id), }, ) \
      .await .map_err(|err| { \
      GoalServiceError::Internal(format!(\"failed to update thread \
      goal: {err}\")) })? .ok_or_else(|| { \
      GoalServiceError::InvalidRequest(format!( \"cannot update \
      goal for thread {thread_id}: no goal exists\" )) }) \
      .map(|goal| (goal, Some(previous_goal)))? };" };
  { source = "ext/goal/src/extension.rs"; line = 435; end_line = 443;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let reason = if input.error.is_usage_limit() { \
      ActiveGoalStopReason::UsageLimit } else { \
      ActiveGoalStopReason::TurnError };" };
  { source = "ext/goal/src/extension.rs"; line = 579; end_line = 597;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let exposure = if config.as_ref().is_some_and(|config| \
      config.deferred) && step_store .get::<ModelInfo>() \
      .is_some_and(|model| model.supports_search_tool) && \
      step_store .get::<ToolPolicy>() .or_else(|| \
      thread_store.get::<ToolPolicy>()) .is_none_or(|policy| \
      policy.allows(&ToolName::plain(TOOL_SEARCH_TOOL_NAME))) && \
      step_store.get::<Arc<[DynamicToolSpec]>>().is_none_or(|tools| \
      { tools.iter().all(|tool| match tool { \
      DynamicToolSpec::Function(tool) => tool.name != \
      TOOL_SEARCH_TOOL_NAME, DynamicToolSpec::Namespace(namespace) \
      => namespace.name != TOOL_SEARCH_TOOL_NAME, }) }) { \
      ToolExposure::Deferred } else { ToolExposure::Direct };" };
  { source = "ext/goal/src/metrics.rs"; line = 52; end_line = 66;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let effort = if let Some(manager) = manager.upgrade() && let \
      Ok(thread) = manager.get_thread(thread_id).await { let \
      settings = thread.thread_settings_snapshot().await; match \
      settings.reasoning_effort { Some(effort) => Some(effort), \
      None => thread .model_info(&settings.model, \
      &Default::default()) .await .default_reasoning_level \
      .clone(), } } else { None };" };
  { source = "ext/goal/src/runtime.rs"; line = 297; end_line = 308;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let _turn_start_permit = if matches!(reason, \
      ActiveGoalStopReason::EmptyResponse) && \
      accounting.interrupted_turn_id().as_deref() == Some(turn_id) \
      { Some( accounting .turn_start_permit() .await .map_err(|err| \
      err.to_string())?, ) } else { None };" };
  { source = "ext/goal/src/steering.rs"; line = 90; end_line = 94;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let template = if update_plan_enabled { \
      &*CONTINUATION_PROMPT_TEMPLATE } else { \
      &*CONTINUATION_PROMPT_WITHOUT_UPDATE_PLAN };" };
  { source = "ext/goal/tests/accounting.rs"; line = 92; end_line = 96;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let goal_id = if interruption == \"goal\" && turn >= 3 { \
      \"new\" } else { \"goal\" };" };
  { source = "ext/goal/tests/goal_extension_backend.rs"; line = 924; end_line = 928;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = if turn == blocking_turn { \
      codex_state::ThreadGoalStatus::Blocked } else { \
      codex_state::ThreadGoalStatus::Active };" };
  { source = "file-search/src/snapshot.rs"; line = 93; end_line = 97;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let bonus = if exact_length { 3 * NAME_BONUS } else { \
      NAME_BONUS };" };
  { source = "file-search/src/snapshot.rs"; line = 182; end_line = 182;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let haystack = if matched_name { basename(path) } else { path \
      };" };
  { source = "file-system/src/local_logs.rs"; line = 56; end_line = 72;
    kind = "block"; pattern_kind = "ident"; context = "after-attribute";
    terminator = "semicolon";
    text = "let directory = { use std::os::unix::fs::MetadataExt; let \
      directory = std::fs::File::open(&path)?; \
      directory.try_lock_shared()?; let locked = \
      directory.metadata()?; let current = \
      std::fs::metadata(&path)?; if !locked.is_dir() || \
      (current.dev(), current.ino()) != (locked.dev(), \
      locked.ino()) { return Err(io::Error::new( \
      io::ErrorKind::NotFound, \"log directory changed during \
      initialization\", )); } directory };" };
  { source = "file-watcher/src/file_watcher_tests.rs"; line = 267; end_line = 270;
    kind = "block"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let registration = { let (subscriber, _rx) = \
      watcher.add_subscriber(); \
      subscriber.register_path(skills.clone(), true) };" };
  { source = "file-watcher/src/lib.rs"; line = 487; end_line = 506;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let actual = { let Some(subscriber) = \
      state.subscribers.get_mut(&subscriber_id) else { return \
      false; }; match \
      subscriber.watched_paths.entry(registration.key.clone()) { \
      std::collections::hash_map::Entry::Occupied(mut entry) => { \
      entry.get_mut().count += 1; entry.get().actual.clone() } \
      std::collections::hash_map::Entry::Vacant(entry) => { \
      entry.insert(SubscriberWatchState { actual: \
      registration.actual.clone(), count: 1, last_exists: \
      registration.key.matched.path.exists(), fallback: \
      registration.fallback, }); registration.actual.clone() } } };" };
  { source = "file-watcher/src/lib.rs"; line = 554; end_line = 569;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let actual = { let Some(subscriber) = \
      state.subscribers.get_mut(&subscriber_id) else { return; }; \
      let Some(subscriber_watch_state) = \
      subscriber.watched_paths.get_mut(subscriber_watch) else { \
      continue; }; let actual = \
      subscriber_watch_state.actual.clone(); \
      subscriber_watch_state.count = \
      subscriber_watch_state.count.saturating_sub(1); if \
      subscriber_watch_state.count == 0 { \
      subscriber.watched_paths.remove(subscriber_watch); } actual \
      };" };
  { source = "file-watcher/src/lib.rs"; line = 750; end_line = 810;
    kind = "block"; pattern_kind = "ident-typed"; context = "block-head";
    terminator = "semicolon";
    text = "let subscribers_to_notify: Vec<(WatchSender, Vec<PathBuf>)> = \
      { let mut state = state .write() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); let mut \
      actual_watch_moves = Vec::new(); let mut \
      subscribers_to_notify = Vec::new(); for subscriber in \
      state.subscribers.values_mut() { let mut changed_paths = \
      Vec::new(); for event_path in event_paths { if subscriber \
      .excluded_event_roots .iter() .any(|root| \
      event_path.starts_with(root)) { continue; } for \
      (subscriber_watch, subscriber_watch_state) in &mut \
      subscriber.watched_paths { if let Some(path) = \
      changed_path_for_event( subscriber_watch, \
      subscriber_watch_state, event_path, ) && !subscriber \
      .excluded_roots .iter() .any(|root| path.starts_with(root)) { \
      changed_paths.push(path); } let (new_actual, _new_matched, \
      fallback) = actual_watch_path(&subscriber_watch.requested); \
      subscriber_watch_state.fallback |= fallback; if \
      subscriber_watch_state.actual != new_actual { let old_actual \
      = subscriber_watch_state.actual.clone(); let count = \
      subscriber_watch_state.count; subscriber_watch_state.actual = \
      new_actual.clone(); actual_watch_moves.push((old_actual, \
      new_actual, count)); } } } if !changed_paths.is_empty() { \
      subscribers_to_notify.push((subscriber.tx.clone(), \
      changed_paths)); } } let mut inner_guard: \
      Option<std::sync::MutexGuard<'_, FileWatcherInner>> = None; \
      for (old_actual, new_actual, count) in actual_watch_moves { \
      Self::apply_actual_watch_move( &mut state.path_ref_counts, \
      old_actual, new_actual, count, inner, &mut inner_guard, ); } \
      subscribers_to_notify };" };
  { source = "git-utils/src/apply.rs"; line = 374; end_line = 378;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let unquoted = if (first == '\"' || first == '\\'') && last \
      == first && trimmed.len() >= 2 { \
      unescape_c_string(&trimmed[1..trimmed.len() - 1]) } else { \
      trimmed.to_string() };" };
  { source = "git-utils/src/baseline.rs"; line = 503; end_line = 507;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let old_header = if old_bytes.is_some() { format!(\"a/{}\", \
      change.path) } else { \"/dev/null\".to_string() };" };
  { source = "git-utils/src/baseline.rs"; line = 508; end_line = 512;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let new_header = if new_bytes.is_some() { format!(\"b/{}\", \
      change.path) } else { \"/dev/null\".to_string() };" };
  { source = "git-utils/src/branch.rs"; line = 30; end_line = 35;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let preferred_ref = if let Some(upstream) = \
      resolve_upstream_if_remote_ahead(repo_root.as_path(), \
      branch)? { resolve_branch_ref(repo_root.as_path(), \
      &upstream)?.unwrap_or(branch_ref) } else { branch_ref };" };
  { source = "git-utils/src/fsmonitor.rs"; line = 80; end_line = 104;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let configured = if [\"true\", \"yes\", \"on\"] .iter() \
      .any(|value| config.eq_ignore_ascii_case(value)) { true } \
      else if [\"false\", \"no\", \"off\"] .iter() .any(|value| \
      config.eq_ignore_ascii_case(value)) { false } else { let \
      typed_args = [ \"config\", \"--null\", \"--type=bool\", \
      \"--fixed-value\", \"--get\", \"core.fsmonitor\", config, ]; \
      matches!( runner.run_probe(&typed_args).await.as_deref(), \
      Some(b\"true\\0\") ) };" };
  { source = "git-utils/src/git_process_tests.rs"; line = 25; end_line = 37;
    kind = "block"; pattern_kind = "ident-mut"; context = "after-attribute";
    terminator = "semicolon";
    text = "let mut command = { let mut command = \
      Command::new(\"/bin/sh\"); let wrapper_command = match \
      wrapper_lifetime { GitWrapperLifetime::WaitForChild => { \
      r#\"( : > \"$CHILD_READY_FILE\"; while [ ! -f \
      \"$RELEASE_CHILD_FILE\" ]; do sleep 0.01; done; sleep 1; : > \
      \"$CHILD_SURVIVED_FILE\"; sleep 60 ) & child_pid=$!; printf \
      '%s\\n' \"$child_pid\" > \"$CHILD_PID_FILE\"; wait \
      \"$child_pid\"\"# } GitWrapperLifetime::ExitBeforeTimeout => \
      { r#\"( : > \"$CHILD_READY_FILE\"; while [ ! -f \
      \"$RELEASE_CHILD_FILE\" ]; do sleep 0.01; done; sleep 1; : > \
      \"$CHILD_SURVIVED_FILE\"; sleep 60 ) & child_pid=$!; printf \
      '%s\\n' \"$child_pid\" > \"$CHILD_PID_FILE\"; while [ ! -f \
      \"$RELEASE_WRAPPER_FILE\" ]; do sleep 0.01; done\"# } }; \
      command.args([\"-c\", wrapper_command]); command };" };
  { source = "git-utils/src/git_process_tests.rs"; line = 39; end_line = 75;
    kind = "block"; pattern_kind = "ident-mut"; context = "after-attribute";
    terminator = "semicolon";
    text = "let mut command = { let script = \
      temp_dir.path().join(\"git_wrapper.py\"); std::fs::write( \
      &script, r#\"import os\nfrom pathlib import Path\nimport \
      subprocess\nimport sys\nimport time\n\ndef wait_for(name):\n  \
        while not Path(os.environ[name]).exists():\n        \
      time.sleep(0.025)\n\nif sys.argv[1] == \"child\":\n    \
      Path(os.environ[\"CHILD_READY_FILE\"]).touch()\n    \
      wait_for(\"RELEASE_CHILD_FILE\")\n    time.sleep(1)\n    \
      Path(os.environ[\"CHILD_SURVIVED_FILE\"]).touch()\n    \
      time.sleep(60)\nelse:\n    child = \
      subprocess.Popen([sys.executable, __file__, \"child\"])\n    \
      Path(os.environ[\"CHILD_PID_FILE\"]).write_text(str(child.pid))\n \
         if sys.argv[1] == \"wait\":\n        child.wait()\n    \
      else:\n        wait_for(\"RELEASE_WRAPPER_FILE\")\n\"#, ) \
      .expect(\"write Git wrapper fixture\"); let mut command = \
      Command::new(\"python.exe\"); command.arg(script).arg(match \
      wrapper_lifetime { GitWrapperLifetime::WaitForChild => \
      \"wait\", GitWrapperLifetime::ExitBeforeTimeout => \"exit\", \
      }); command };" };
  { source = "git-utils/src/info.rs"; line = 38; end_line = 42;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let base = if base_dir.is_dir() { base_dir } else { \
      base_dir.parent()? };" };
  { source = "git-utils/src/info.rs"; line = 617; end_line = 648;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let count_output = if let Some(local_count) = \
      run_git_command_with_timeout(&[\"rev-list\", \"--count\", \
      &format!(\"{branch}..HEAD\")], cwd) .await { if \
      local_count.status.success() { local_count } else if let \
      Some(remote_ref) = &found_remote_ref { match \
      run_git_command_with_timeout( &[\"rev-list\", \"--count\", \
      &format!(\"{remote_ref}..HEAD\")], cwd, ) .await { \
      Some(remote_count) => remote_count, None => return None, } } \
      else { return None; } } else if let Some(remote_ref) = \
      &found_remote_ref { match run_git_command_with_timeout( \
      &[\"rev-list\", \"--count\", \
      &format!(\"{remote_ref}..HEAD\")], cwd, ) .await { \
      Some(remote_count) => remote_count, None => return None, } } \
      else { return None; };" };
  { source = "git-utils/src/info.rs"; line = 726; end_line = 726;
    kind = "if"; pattern_kind = "ident-typed"; context = "block-head";
    terminator = "semicolon";
    text = "let null_device: &str = if cfg!(windows) { \"NUL\" } else { \
      \"/dev/null\" };" };
  { source = "git-utils/src/info.rs"; line = 785; end_line = 799;
    kind = "if"; pattern_kind = "ident-typed"; context = "block-head";
    terminator = "semicolon";
    text = "let mut branches: Vec<String> = if let Some(out) = \
      run_git_command_with_timeout( &[\"for-each-ref\", \
      \"--format=%(refname:short)\", \"refs/heads\"], cwd, ) .await \
      && out.status.success() { \
      String::from_utf8_lossy(&out.stdout) .lines() .map(|s| \
      s.trim().to_string()) .filter(|s| !s.is_empty()) .collect() } \
      else { Vec::new() };" };
  { source = "git-utils/src/info/remotes.rs"; line = 87; end_line = 87;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let name = if name.is_empty() { \".url\" } else { name };" };
  { source = "git-utils/src/status.rs"; line = 200; end_line = 222;
    kind = "block"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let result = { let mut runs = runs .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner); if let \
      Some(result) = runs .get(&key) .and_then(WeakShared::upgrade) \
      .filter(|result| result.peek().is_none()) { result } else { \
      runs.retain(|_, result| { result .upgrade() \
      .is_some_and(|result| result.peek().is_none()) }); let result \
      = run().boxed().shared(); if let Some(weak_result) = \
      result.downgrade() { runs.insert(key, weak_result); } result \
      } };" };
  { source = "git-utils/src/trust.rs"; line = 241; end_line = 245;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let main_git_dir_uri = if main_metadata.is_directory { \
      main_dot_git_uri } else { read_gitdir_file(fs, \
      &main_dot_git_uri).await? };" };
  { source = "git-utils/src/worktree.rs"; line = 51; end_line = 73;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let common_dir = if entry_type.is_dir() { \
      canonicalize_native(&git_entry)? } else if \
      entry_type.is_file() { let git_dir = \
      read_git_path(&git_entry, &checkout_root, \"gitdir:\")?; if \
      !git_dir.is_dir() { return None; } let common_dir = \
      read_git_path(&git_dir.join(\"commondir\"), &git_dir, \"\")?; \
      if !common_dir.is_dir() { return None; } let registered_root \
      = canonicalize_native(common_dir.join(\"worktrees\"))?; if \
      git_dir.parent()? != registered_root { return None; } let \
      backlink = read_git_path(&git_dir.join(\"gitdir\"), &git_dir, \
      \"\")?; if backlink != canonicalize_native(&git_entry)? { \
      return None; } common_dir } else { return None; };" };
  { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 322; end_line = 331;
    kind = "if"; pattern_kind = "tuple"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let (word, next, is_bare) = if chars[index] == '\\'' { let \
      (word, next) = parse_single_quoted(&chars, index)?; (word, \
      next, false) } else if chars[index] == '\"' { let (word, \
      next) = parse_double_quoted(&chars, index)?; (word, next, \
      false) } else { let (word, next) = parse_bare_word(&chars, \
      index)?; (word, next, true) };" };
  { source = "shell-command/src/command_safety/windows_dangerous_commands.rs"; line = 90; end_line = 100;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let kind = if words.first().is_some_and(|word| { \
      is_powershell_executable(word) || matches!( \
      executable_basename(word).as_deref(), Some(\"cmd\" | \
      \"cmd.exe\" | \"wt\" | \"wt.exe\") ) }) { \
      PowerShellCommandKind::Opaque } else { \
      PowerShellCommandKind::IndependentLiteral };" };
  { source = "shell-command/src/parse_command.rs"; line = 1426; end_line = 1430;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let command = if cfg!(windows) { \
      \"C:\\\\windows\\\\System32\\\\WindowsPowerShell\\\\v1.0\\\\powershell.exe\" \
      } else { \"/usr/local/bin/powershell.exe\" };" };
  { source = "shell-command/src/parse_command.rs"; line = 1476; end_line = 1480;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let parts = if contains_connectors(&normalized) { \
      split_on_connectors(&normalized) } else { vec![normalized] };" };
  { source = "shell-command/src/parse_command.rs"; line = 1853; end_line = 1853;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let path_index = if has_pattern { 0 } else { 1 };" };
  { source = "shell-command/src/parse_command.rs"; line = 2489; end_line = 2512;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let path = if head == \"cat\" { single_non_flag_operand(tail, \
      &[]) } else { if tail.iter().all(|argument| { \
      !argument.starts_with('-') || [\"-Raw\", \"-Path\", \
      \"-LiteralPath\"] .iter() .any(|flag| \
      argument.eq_ignore_ascii_case(flag)) }) { \
      single_non_flag_operand(tail, &[]) } else { None } \
      .filter(|path| { !path.is_empty() && !path.starts_with('-') \
      && path.chars().all(|character| { character.is_alphanumeric() \
      || matches!(character, ' ' | '/' | '\\\\' | '.' | '-' | '_' | \
      ':') }) }) };" };
  { source = "shell-command/src/powershell.rs"; line = 21; end_line = 25;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let script = if trimmed.starts_with(UTF8_OUTPUT_PREFIX) { \
      script.to_string() } else { \
      format!(\"{UTF8_OUTPUT_PREFIX}{script}\") };" };
  { source = "shell-command/src/powershell.rs"; line = 194; end_line = 198;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let command = if cfg!(windows) { \
      \"C:\\\\windows\\\\System32\\\\WindowsPowerShell\\\\v1.0\\\\powershell.exe\".to_string() \
      } else { \"/usr/local/bin/powershell.exe\".to_string() };" };
  { source = "shell-command/src/shell_detect.rs"; line = 437; end_line = 445;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let shell_with_fallback = if cfg!(target_os = \"macos\") { \
      user_default_shell .or_else(|| get_shell(ShellType::Zsh)) \
      .or_else(|| get_shell(ShellType::Bash)) } else { \
      user_default_shell .or_else(|| get_shell(ShellType::Bash)) \
      .or_else(|| get_shell(ShellType::Zsh)) };" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 84; end_line = 88;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let declarations = if options.declarations { \
      exports::script(shell_type) } else { String::new() };" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 309; end_line = 322;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let startup_environment = if shell_type == ShellType::Sh && \
      let Some(start) = remaining .windows(startup_marker.len()) \
      .position(|part| part == startup_marker) { remaining = \
      &remaining[start + startup_marker.len()..]; let path = \
      String::from_utf8_lossy(take_record(&mut remaining)?); let \
      environment = remaining; while !take_record(&mut \
      remaining)?.is_empty() {} let environment = \
      &environment[..environment.len() - remaining.len() - 1]; \
      Some(CapturedStartupEnvironment { path, environment }) } else \
      { None };" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 408; end_line = 451;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let value = if let Some(array) = array { let mut cursor = \
      array.walk(); let values = array .named_children(&mut cursor) \
      .map(|node| { literals::literal_word_bytes( node, &source, \
      shell_type, literals::Quoting::Posix, ) }) \
      .collect::<Option<Vec<_>>>(); let separator = \
      array.parent().and_then(|node| node.next_named_sibling()); \
      let separator = if let Some(separator) = separator && \
      separator.kind() == \"variable_name\" { separator \
      .utf8_text(source.as_bytes()) .ok() .map(|value| \
      value.as_bytes().to_vec()) } else if let Some(separator) = \
      separator { literals::literal_word_bytes( separator, &source, \
      shell_type, literals::Quoting::Posix, ) } else { \
      Some(vec![b':']) }; match (values, separator) { \
      (Some(values), Some(separator)) => \
      ExportValue::TiedArray(CapturedArray { span: \
      array.byte_range(), values, separator, }), _ => \
      ExportValue::UnparsedArray, } } else if tied { \
      ExportValue::UnparsedArray } else { ExportValue::Plain };" };
  { source = "shell-command/src/shell_snapshot_capture.rs"; line = 422; end_line = 438;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let separator = if let Some(separator) = separator && \
      separator.kind() == \"variable_name\" { separator \
      .utf8_text(source.as_bytes()) .ok() .map(|value| \
      value.as_bytes().to_vec()) } else if let Some(separator) = \
      separator { literals::literal_word_bytes( separator, &source, \
      shell_type, literals::Quoting::Posix, ) } else { \
      Some(vec![b':']) };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 31; end_line = 36;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let shell_type = if shell_type == ShellType::Sh && \
      script.starts_with(super::BASH_SH_SNAPSHOT_HEADER) { \
      ShellType::Bash } else { shell_type };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 165; end_line = 171;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let text = if strip_tabs { text.split_inclusive('\\n') \
      .map(|line| line.trim_start_matches('\\t')) \
      .collect::<String>() } else { text.to_string() };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 199; end_line = 264;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let declaration = if node.kind() == \"command\" { let mut \
      cursor = node.walk(); for argument in node \
      .child_by_field_name(\"name\") .into_iter() \
      .chain(node.children_by_field_name(\"argument\", &mut \
      cursor)) { let word = literal_word_bytes(argument, script, \
      shell_type, quoting); if shell_type == ShellType::Zsh && let \
      Some((previous_range, previous_word)) = \
      command_words.last_mut() && has_continuation_gap(script, \
      previous_range.end, argument.start_byte()) { *previous_word = \
      previous_word.take().zip(word).map(|(mut previous, word)| { \
      previous.extend(word); previous }); previous_range.end = \
      argument.end_byte(); } else { \
      command_words.push((argument.byte_range(), word)); } } let \
      mut arguments = command_words.iter().map(|(_, word)| { \
      word.as_ref() .map(|word| \
      String::from_utf8_lossy(word).into_owned()) }); let mut name \
      = arguments.next().flatten(); loop { match \
      name.take().as_deref() { Some( name @ (\"alias\" | \
      \"declare\" | \"typeset\" | \"local\" | \"readonly\" | \
      \"export\"), ) => { break Some(name.to_string()); } \
      Some(\"noglob\" | \"-\") if shell_type == ShellType::Zsh => { \
      name = arguments.next().flatten(); } Some(\"time\") => { name \
      = arguments.next().flatten(); if shell_type == \
      ShellType::Bash && name.as_deref() == Some(\"-p\") { name = \
      arguments.next().flatten(); } } Some(prefix @ (\"builtin\" | \
      \"command\")) => { name = arguments.next().flatten(); if \
      prefix == \"command\" { while \
      name.as_deref().is_some_and(|argument| { \
      argument.strip_prefix('-').is_some_and(|options| { \
      !options.is_empty() && options.bytes().all(|byte| byte == \
      b'p') }) }) { name = arguments.next().flatten(); } } if \
      (prefix == \"command\" || prefix == \"builtin\" && shell_type \
      != ShellType::Zsh) && name.as_deref() == Some(\"--\") { name \
      = arguments.next().flatten(); } } _ => break None, } } } else \
      { None };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 337; end_line = 347;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let body = if may_initialize_array { let body = body \
      .trim_start_matches(\"${__codex_snapshot_dynamic}\") \
      .trim_end_matches(\"${__codex_snapshot_dynamic}\"); if \
      !body.starts_with('(') || !body.ends_with(')') { continue; } \
      format!(\"_={body}\") } else { body.to_string() };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 514; end_line = 521;
    kind = "if"; pattern_kind = "ident"; context = "after-close-brace";
    terminator = "semicolon";
    text = "let words = if shell_type == ShellType::Zsh && node.kind() == \
      \"word\" && context.is_some_and(|parent| parent.kind() == \
      \"string\") { shlex::split(&format!(\"\\\"{text}\\\"\"))? } \
      else { shlex::split(text)? };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 484; end_line = 488;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let capture = if matches!(shell_type, ShellType::Sh) { \
      capture_script } else { format!(\"emit_source() {{ cat \
      <<'EOF'\\n{function_value}\\nEOF\\n}}\\n{capture_script}\") \
      };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 489; end_line = 493;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let capture = if matches!(shell_type, ShellType::Sh | \
      ShellType::Zsh) { format!(\"export APP_SETTING \
      EXCLUDED_SETTING\\n{capture}\") } else { capture };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 551; end_line = 555;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let function_value = if matches!(shell_type, ShellType::Sh) { \
      String::new() } else { format!(\"{function_value}\\n\") };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 556; end_line = 560;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let exported_setting = if matches!(shell_type, ShellType::Sh \
      | ShellType::Zsh) { \"production\\n\" } else { \"\" };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 692; end_line = 692;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let flags = if unique { \"-UT\" } else { \"-T\" };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 935; end_line = 944;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let expected = if shell_type == ShellType::Zsh { let replay = \
      Command::new(shell) .args([\"-fc\", \
      &format!(\"{snapshot}\\nprint -rn -- $aliases[helper]\")]) \
      .env_clear() .output()?; assert!(replay.status.success(), \
      \"{replay:?}\"); String::from_utf8(replay.stdout)? } else { \
      value.clone() };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1312; end_line = 1317;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let original = if captured.contains('\\0') { let capture = \
      CapturedSnapshot::parse(shell_type, \
      captured.as_bytes()).unwrap(); format!(\"{}{}\", \
      capture.state, capture.aliases) } else { captured };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1338; end_line = 1342;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let setup = if shell_type == ShellType::Bash { \"shopt -s \
      expand_aliases\\n\" } else { \"\" };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1693; end_line = 1697;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let replay_command = if invokes_inner { \". \\\"$1\\\"; . \
      \\\"$2\\\"; . \\\"$3\\\"\" } else { \". \\\"$1\\\"; . \
      \\\"$2\\\"\" };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1703; end_line = 1707;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let native_command = if invokes_inner { format!(\"{body}\\n. \
      \\\"$1\\\"\") } else { body.to_string() };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1804; end_line = 1804;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "semicolon";
    text = "let unset_source = if source_present { \"\" } else { \"unset \
      GH_TOKEN\" };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1821; end_line = 1826;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let brokered_keys = if source_present { keys.as_slice() } \
      else { original.remove(\"GH_TOKEN\"); &[] };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1834; end_line = 1839;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let allowed_keys = if source_allowed { keys.as_slice() } else \
      { allowed.remove(\"GH_TOKEN\"); &[] };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 1919; end_line = 1924;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let allowed_brokered_keys = if source_allowed { \
      brokered_keys.as_slice() } else { \
      allowed.remove(\"GH_TOKEN\"); &[] };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2266; end_line = 2270;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let framed = if source_only { format!(\"# Snapshot \
      file\\n{snapshot}\\0\\0\\0\") } else { snapshot.clone() };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2322; end_line = 2327;
    kind = "if"; pattern_kind = "ident"; context = "block-head";
    terminator = "method-chain";
    text = "let capture = if source_capture { \
      super::snapshot_source_capture_script(shell_type, \
      CAPTURE_NON_INTERACTIVE) } else { \
      snapshot_capture_script(shell_type, CAPTURE_NON_INTERACTIVE) \
      } .unwrap();" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2328; end_line = 2332;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let shadow = if source_capture && shell_type == \
      ShellType::Zsh { \"alias alias=false\\n\" } else { \"\" };" };
  { source = "shell-command/src/shell_snapshot_tests.rs"; line = 2340; end_line = 2344;
    kind = "if"; pattern_kind = "ident"; context = "after-semicolon";
    terminator = "semicolon";
    text = "let restore = if source_replay { \". \\\"$1\\\"\" } else { \
      \"eval \\\"$(cat \\\"$1\\\")\\\"\" };" };
]
