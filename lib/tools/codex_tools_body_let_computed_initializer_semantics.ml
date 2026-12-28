(* Completeness deepening round 82 (2026-12-26, tools
   line): body-level remaining statement let bindings
   with a computed initializer head -- a closure, a
   top-level operator expression or a macro
   invocation -- the initializer-head shapes the
   earlier call/place/literal/struct/match/await/
   combinator partitions expressly deferred, 510
   occurrences in all (see
   codex_body_let_computed_initializer_semantics
   for the census definition, the 64,250 primary-lens
   total and the shared semantic core).  This module
   bodies the remaining crates share: 137 (code-mode-runtime 37, git-utils 17, shell-command 17, code-mode-host 15, code-mode-protocol 11, code-mode 10, ext/goal 10, file-search 10, exec-server-protocol 3, file-watcher 3, apply-patch 2, tools 2)
   occurrences semantic 1:1, each occurrence a record
   of source, line, end_line, initializer_kind
   ([closure] / [operator] / [macro]), head_leaf (the
   operator symbol, the macro leaf, or [closure]),
   pattern_kind ([ident] / [mut-ident] / [tuple]) and
   statement text verbatim with whitespace outside
   string literals collapsed (comments dropped where
   collapsing would let them swallow code), in source
   order.  The initializer evaluates first, in full,
   and the pattern binds only after it completes: a
   closure captures without running its body,
   [&&] / [||] short-circuit closed, a comparison
   binds exactly what the operands decide, a macro
   binds exactly its written arms, and a fallible
   [?] inside any of them propagates before any name
   exists.  ococ overlap: OCaml [let] / [fun] has no
   Rust capture, [move] / [async] closure or
   macro-expansion surface to reuse; registered only,
   no replacement.  *)

open Codex_body_let_computed_initializer_semantics

let bodied_occurrences = 137

let all_occurrences : computed_initializer_let list =
  [
    { source = "apply-patch/src/invocation.rs"; line = 346;
      end_line = 352;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let cd_error = |source| IoError { context: format!( \"Cannot \
      change directory to {}\", path.inferred_native_path_string() ), \
      source, };" };
    { source = "apply-patch/src/seek_sequence.rs"; line = 30;
      end_line = 30;
      initializer_kind = "operator";
      head_leaf = "-";
      pattern_kind = "ident";
      text = "let eof_start = lines.len() - pattern.len();" };
    { source = "code-mode-host/src/grpc/conversions_tests.rs"; line = 46;
      end_line = 56;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let request = |definition| proto::ExecuteRequest { \
      catalog_revision: None, session_id: \"session\".to_string(), \
      execution_id: \"execution\".to_string(), tool_call_id: \
      \"call\".to_string(), source: String::new(), \
      namespace_instructions: HashMap::new(), enabled_tools: \
      vec![definition], yield_time_ms: None, max_output_tokens: None, \
      };" };
    { source = "code-mode-host/src/grpc/delegate.rs"; line = 63;
      end_line = 73;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let result = tokio::select! { biased; result = receiver => \
      result .map_err(|_| \"code-mode client closed before returning \
      tool output\".to_string())?, _ = cancellation.cancelled() => { \
      Err(\"code mode delegate request cancelled\".to_string()) } _ = \
      session.closed.cancelled() => { Err(\"code-mode session closed \
      before returning tool output\".to_string()) } };" };
    { source = "code-mode-host/src/grpc/events.rs"; line = 43;
      end_line = 49;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let event = tokio::select! { _ = writer_closed.cancelled() => \
      return, event = receiver.recv() => match event { Some(event) => \
      event, None => return, }, };" };
    { source = "code-mode-host/src/grpc/events.rs"; line = 88;
      end_line = 98;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let permit = tokio::select! { biased; _ = \
      self.closed.cancelled() => { return Err(\"code-mode session \
      event stream is closed\".to_string()); } _ = \
      cancellation.cancelled() => { return Err(\"code-mode session \
      event was cancelled\".to_string()); } permit = \
      Arc::clone(&self.permits).acquire_owned() => permit .map_err(|_| \
      \"code-mode session event queue is closed\".to_string())?, };" };
    { source = "code-mode-host/src/grpc/mod.rs"; line = 238;
      end_line = 245;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let started = tokio::select! { _ = session.closed.cancelled() => \
      { return Err(Status::cancelled(\"code-mode session is \
      closed\")); } result = \
      session.runtime.execute_with_catalog(request, catalog_revision, \
      Arc::new(delegate::GrpcDelegate::new(Arc::downgrade(&session))), \
      Some(yield_signal)) => { \
      result.map_err(Status::failed_precondition)? } };" };
    { source = "code-mode-host/src/grpc/mod.rs"; line = 334;
      end_line = 345;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let outcome = tokio::select! { biased; _ = \
      registration.cancellation().cancelled() => { return \
      Err(Status::cancelled(\"code-mode wait was cancelled\")); } _ = \
      session.closed.cancelled() => { return \
      Err(Status::cancelled(\"code-mode session is closed\")); } \
      outcome = session.runtime.wait(request, \
      Some(registration.yield_signal())) => { \
      outcome.map_err(Status::failed_precondition)? } };" };
    { source = "code-mode-host/src/grpc/mod.rs"; line = 440;
      end_line = 440;
      initializer_kind = "macro";
      head_leaf = "info_span";
      pattern_kind = "ident";
      text = "let open_session_span = \
      tracing::info_span!(\"code_mode_host.grpc.open_session\");" };
    { source = "code-mode-host/src/grpc/mod.rs"; line = 504;
      end_line = 510;
      initializer_kind = "macro";
      head_leaf = "info_span";
      pattern_kind = "ident";
      text = "let execute_span = tracing::info_span!( \
      \"code_mode_host.grpc.execute\", otel.name = \
      \"code_mode_host.grpc.execute\", session.id = \
      %request.session_id, execution.id = %request.execution_id, \
      call_id = %request.tool_call_id, );" };
    { source = "code-mode-host/src/grpc/routing.rs"; line = 165;
      end_line = 180;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "tuple";
      text = "let (subscription_id, permit) = tokio::select! { biased; _ = \
      cancellation.cancelled() => { return Err(\"code mode delegate \
      request cancelled\".to_string()); } _ = self.closed.cancelled() \
      => { return Err(\"code-mode session closed before dispatching \
      its tool call\".to_string()); } reservation = \
      reservations.next() => match reservation { Some(Ok(reservation)) \
      => reservation, Some(Err(_)) => continue, None => { return \
      Err(\"matching code-mode tool subscriptions are \
      unavailable\".to_string()); } }, };" };
    { source = "code-mode-host/tests/capacity.rs"; line = 120;
      end_line = 120;
      initializer_kind = "operator";
      head_leaf = "*";
      pattern_kind = "ident";
      text = "let callbacks = cells * calls_per_cell;" };
    { source = "code-mode-host/tests/grpc.rs"; line = 1098;
      end_line = 1098;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (slow_response, fast_response) = tokio::join!(slow_response, \
      fast_response);" };
    { source = "code-mode-host/tests/grpc.rs"; line = 1484;
      end_line = 1487;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (callback_response, concurrent_response) = tokio::join!( \
      execute(&session, callback, delegate.clone()), execute(&session, \
      request(r#\"text(\"concurrent\")\"#), delegate.clone()), );" };
    { source = "code-mode-host/tests/grpc.rs"; line = 1716;
      end_line = 1721;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let render = |tool| { \
      codex_code_mode_protocol::augment_tool_definition( tool, \
      codex_code_mode_protocol::SchemaComposition::Legacy, ) };" };
    { source = "code-mode-host/tests/grpc/process_metrics_tests.rs"; line = 209;
      end_line = 209;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let startup_deadline = std::time::Instant::now() + \
      Duration::from_secs(60);" };
    { source = "code-mode-host/tests/stdio.rs"; line = 792;
      end_line = 801;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let tool = |name: &str| ToolDefinition { name: name.to_string(), \
      tool_name: ToolName::plain(name), description: String::new(), \
      kind: CodeModeToolKind::Function, input_schema: None, signature: \
      None, input_schema_max_bytes: None, output_schema: None, };" };
    { source = "code-mode-protocol/src/description.rs"; line = 333;
      end_line = 337;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let render = |template: &str| { template .replace(\"{{ \
      default_exec_yield_time_ms }}\", &yield_time) \
      .replace(IMAGE_HELPER_PLACEHOLDER, image_helper) };" };
    { source = "code-mode-protocol/src/description.rs"; line = 429;
      end_line = 430;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let new_entry = incremental_exec_enabled && \
      seen_namespaces.insert(&namespace_description.name);" };
    { source = "code-mode-protocol/src/description.rs"; line = 431;
      end_line = 431;
      initializer_kind = "operator";
      head_leaf = "!=";
      pattern_kind = "ident";
      text = "let new_group = next_namespace != current_namespace;" };
    { source = "code-mode-protocol/src/description.rs"; line = 465;
      end_line = 466;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let bytes = header.as_ref().map_or(0, |text| text.len() + 2) + \
      description.len() + 2;" };
    { source = "code-mode-protocol/src/description.rs"; line = 639;
      end_line = 646;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let render_output_type = |schema: &JsonValue| { \
      render_json_schema_to_typescript_with_budget( schema, \
      DEFAULT_INPUT_SCHEMA_MAX_BYTES, composition, false, ) };" };
    { source = "code-mode-protocol/src/description_override_tests.rs"; line = 254;
      end_line = 272;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let render = |tool: &ToolDefinition, preamble: Option<&str>| { \
      build_exec_tool_description_and_definitions( &[], \
      std::slice::from_ref(tool), &BTreeMap::new(), \
      crate::DEFAULT_EXEC_YIELD_TIME_MS, true, \
      ImageDetailVisibility::Visible, DeferredToolDiscovery::Catalog, \
      false, crate::ToolCatalogFormat::Legacy, \
      SchemaComposition::Legacy, Some(&CodeModeToolMessages { \
      mcp_typescript_preamble: preamble.map(Into::into), \
      ..Default::default() }), ) .0 };" };
    { source = "code-mode-protocol/src/description_override_tests.rs"; line = 302;
      end_line = 325;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let render = |tools: &[ToolDefinition], code_mode_only, \
      guidance: Option<&str>| { \
      build_exec_tool_description_and_definitions( &[], tools, \
      &BTreeMap::new(), crate::DEFAULT_EXEC_YIELD_TIME_MS, \
      code_mode_only, ImageDetailVisibility::Visible, \
      DeferredToolDiscovery::Catalog, false, \
      crate::ToolCatalogFormat::Legacy, SchemaComposition::Legacy, \
      Some(&CodeModeToolMessages { exec: Some(ToolMessage { \
      description: Some(\"\".into()), ..Default::default() }), \
      deferred_nested_tools_guidance: guidance.map(Into::into), \
      mcp_typescript_preamble: Some(\"\".into()), ..Default::default() \
      }), ) .0 };" };
    { source = "code-mode-protocol/src/description_override_tests.rs"; line = 342;
      end_line = 365;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let catalog_guidance = |format| { let (description, _) = \
      build_exec_tool_description_and_definitions( &[], &[], \
      &BTreeMap::new(), crate::DEFAULT_EXEC_YIELD_TIME_MS, false, \
      ImageDetailVisibility::Visible, DeferredToolDiscovery::Catalog, \
      false, format, SchemaComposition::Legacy, None, ); description \
      .lines() .filter(|line| { line.starts_with(\"- Nested tool\") || \
      line.starts_with(\"- `ALL_TOOLS`\") || line.starts_with(\"To \
      find one,\") }) .collect::<Vec<_>>() .join(\"\\n\") };" };
    { source = "code-mode-protocol/src/description_override_tests.rs"; line = 420;
      end_line = 434;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let render = |format| { \
      build_exec_tool_description_and_definitions( &[], &[], \
      &BTreeMap::new(), crate::DEFAULT_EXEC_YIELD_TIME_MS, true, \
      ImageDetailVisibility::Visible, DeferredToolDiscovery::Catalog, \
      true, format, SchemaComposition::Legacy, Some(&messages), ) };" };
    { source = "code-mode-protocol/src/json_schema_types.rs"; line = 103;
      end_line = 106;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let enters_nested_schema_resource = !std::ptr::eq(schema, \
      self.root) && schema .as_object() .is_some_and(|map| \
      map.contains_key(\"$id\"));" };
    { source = "code-mode-protocol/src/json_schema_types.rs"; line = 287;
      end_line = 287;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let array = map.contains_key(\"items\") || \
      map.contains_key(\"prefixItems\");" };
    { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 201;
      end_line = 203;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "mut-ident";
      text = "let mut send = \
      std::pin::pin!(tx.send(RuntimeEvent::ContentItem(OutputItem::InputText \
      { text: \"blocked\".to_string(), })));" };
    { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 685;
      end_line = 691;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let completion = |result_buffered_for| CellEvent::Completed { \
      content_items: \
      OutputCollector::Client(vec![OutputItem::InputText { text: \
      \"done\".to_string(), }]), result_buffered_for, error_text: \
      None, };" };
    { source = "code-mode-runtime/src/cell_actor/types.rs"; line = 159;
      end_line = 165;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let accepting_phase = matches!( *self .phase .lock() \
      .unwrap_or_else(std::sync::PoisonError::into_inner), \
      CellPhase::Running | CellPhase::Completed { .. } );" };
    { source = "code-mode-runtime/src/output/output_collection.rs"; line = 130;
      end_line = 130;
      initializer_kind = "operator";
      head_leaf = "-";
      pattern_kind = "ident";
      text = "let item_index = output.items.len() - 1;" };
    { source = "code-mode-runtime/src/output/output_collection.rs"; line = 259;
      end_line = 259;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let remaining = MAX_OUTPUT_BYTES / 2 - output.head_bytes;" };
    { source = "code-mode-runtime/src/output/output_collection.rs"; line = 328;
      end_line = 328;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let remaining = MAX_OUTPUT_BYTES / 2 - self.head_bytes;" };
    { source = "code-mode-runtime/src/output/output_collection.rs"; line = 338;
      end_line = 338;
      initializer_kind = "operator";
      head_leaf = "-";
      pattern_kind = "ident";
      text = "let excess = *used - MAX_OUTPUT_BYTES;" };
    { source = "code-mode-runtime/src/output/output_collection.rs"; line = 452;
      end_line = 452;
      initializer_kind = "operator";
      head_leaf = "-";
      pattern_kind = "ident";
      text = "let skipped = tail_start - head_end;" };
    { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 37;
      end_line = 43;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let capacity = |item: &RetainedItem| match item { \
      RetainedItem::Content(OutputItem::InputText { text }) => \
      text.capacity(), RetainedItem::Content(OutputItem::InputImage { \
      image_url, .. }) => image_url.capacity(), \
      RetainedItem::Content(OutputItem::InputAudio { audio_url }) => \
      audio_url.capacity(), RetainedItem::Gap(_) => 0, \
      RetainedItem::Partial(text) => \
      text.blocks.iter().map(String::capacity).sum(), };" };
    { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 103;
      end_line = 103;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let half = MAX_OUTPUT_BYTES / 2;" };
    { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 139;
      end_line = 139;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let half = MAX_OUTPUT_BYTES / 2;" };
    { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 161;
      end_line = 161;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let half = MAX_OUTPUT_ITEMS / 2;" };
    { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 186;
      end_line = 186;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let half = MAX_OUTPUT_ITEMS / 2;" };
    { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 202;
      end_line = 202;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let half = MAX_OUTPUT_BYTES / 2;" };
    { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 278;
      end_line = 278;
      initializer_kind = "operator";
      head_leaf = "*";
      pattern_kind = "ident";
      text = "let writes = 2 * MAX_OUTPUT_ITEMS;" };
    { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 283;
      end_line = 283;
      initializer_kind = "operator";
      head_leaf = "/";
      pattern_kind = "ident";
      text = "let recent = MAX_OUTPUT_BYTES / 2 / chunk.len();" };
    { source = "code-mode-runtime/src/output/output_render.rs"; line = 160;
      end_line = 160;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let after = index + usize::from(offset != 0);" };
    { source = "code-mode-runtime/src/runtime/callbacks_tests.rs"; line = 146;
      end_line = 146;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "ident";
      text = "let tc = std::pin::pin!(v8::TryCatch::new(scope));" };
    { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 31;
      end_line = 31;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "mut-ident";
      text = "let mut next = std::pin::pin!(raw.reserve());" };
    { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 100;
      end_line = 100;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "mut-ident";
      text = "let mut send = \
      std::pin::pin!(tx.send(RuntimeEvent::YieldRequested));" };
    { source = "code-mode-runtime/src/runtime/globals.rs"; line = 101;
      end_line = 101;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "ident";
      text = "let tc = std::pin::pin!(v8::TryCatch::new(scope));" };
    { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 12;
      end_line = 12;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "ident";
      text = "let tc = std::pin::pin!(v8::TryCatch::new(scope));" };
    { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 65;
      end_line = 65;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "ident";
      text = "let tc = std::pin::pin!(v8::TryCatch::new(scope));" };
    { source = "code-mode-runtime/src/runtime/module_loader.rs"; line = 70;
      end_line = 70;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let is_mcp = matches!(result, \
      CodeModeToolResult::McpCallToolResult(_));" };
    { source = "code-mode-runtime/src/runtime/timers.rs"; line = 90;
      end_line = 90;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "ident";
      text = "let tc = std::pin::pin!(v8::TryCatch::new(scope));" };
    { source = "code-mode-runtime/src/runtime/value.rs"; line = 37;
      end_line = 37;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "ident";
      text = "let tc = std::pin::pin!(v8::TryCatch::new(scope));" };
    { source = "code-mode-runtime/src/runtime/value.rs"; line = 276;
      end_line = 276;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "ident";
      text = "let tc = std::pin::pin!(v8::TryCatch::new(scope));" };
    { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 59;
      end_line = 59;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let emitted = MAX_OUTPUT_ITEMS + 100;" };
    { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 197;
      end_line = 197;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let emitted = MAX_OUTPUT_ITEMS + 100;" };
    { source = "code-mode-runtime/src/service_tests.rs"; line = 419;
      end_line = 422;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (startup, response) = tokio::join!( \
      wait_until_tool_started(&delegate), started.initial_response(), \
      );" };
    { source = "code-mode-runtime/src/service_tests.rs"; line = 450;
      end_line = 453;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (startup, terminated) = tokio::join!( \
      wait_until_tool_started(&delegate), \
      service.terminate(cell_id(\"1\").into()), );" };
    { source = "code-mode-runtime/src/service_tests.rs"; line = 557;
      end_line = 564;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let register = |service: &InProcessCodeModeSession, revision, \
      description: &str| { let mut request = execute_request(\"\"); \
      request.enabled_tools = vec![ToolDefinition { description: \
      description.to_string(), ..echo_tool() }]; \
      service.runtime_request(request, Some(revision)) };" };
    { source = "code-mode-runtime/src/session_runtime/mod.rs"; line = 294;
      end_line = 300;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "mut-ident";
      text = "let mut stored_values = tokio::select! { biased; _ = \
      cancellation_token.cancelled() => { return \
      CompletionCommit::Rejected; } stored_values = \
      self.inner.stored_values.lock() => stored_values, };" };
    { source = "code-mode-runtime/src/ui/engine.rs"; line = 121;
      end_line = 121;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "ident";
      text = "let tc = std::pin::pin!(v8::TryCatch::new(scope));" };
    { source = "code-mode-runtime/src/ui/engine.rs"; line = 184;
      end_line = 184;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "ident";
      text = "let tc = std::pin::pin!(v8::TryCatch::new(scope));" };
    { source = "code-mode-runtime/src/ui/workers_tests.rs"; line = 14;
      end_line = 18;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let dispatch = || HostMessage::Dispatch { id: 0, export: \
      \"default\".into(), return_mode: ReturnMode::Sync, };" };
    { source = "code-mode-runtime/src/ui/workers_tests.rs"; line = 93;
      end_line = 109;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let dispatch = |instance: &Arc<Instance>, id| { let packet = \
      Packet { instance: instance.id, message: HostMessage::Dispatch { \
      id, export: \"run\".into(), return_mode: ReturnMode::Sync, }, }; \
      admit_turn( packet, Arc::clone(instance), &watchdog.observer, \
      &command_tx, ) .unwrap(); };" };
    { source = "code-mode/src/grpc_session/callbacks.rs"; line = 46;
      end_line = 50;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let message = tokio::select! { biased; _ = \
      inner.stopped.cancelled() => return, message = stream.message() \
      => message, };" };
    { source = "code-mode/src/grpc_session/callbacks.rs"; line = 302;
      end_line = 306;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let result = tokio::select! { biased; _ = \
      self.stopped.cancelled() => return, result = callback => result, \
      };" };
    { source = "code-mode/src/grpc_session/conversion_tests.rs"; line = 70;
      end_line = 79;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let definition = |name: &str| ToolDefinition { name: \
      format!(\"work__{name}\"), tool_name: \
      ToolName::namespaced(\"work\", name), description: \
      format!(\"Read {name}\"), kind: CodeModeToolKind::Function, \
      signature: None, input_schema: None, input_schema_max_bytes: \
      None, output_schema: None, };" };
    { source = "code-mode/src/grpc_session/deadline.rs"; line = 57;
      end_line = 63;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let result = tokio::select! { biased; _ = \
      session.stopped.cancelled() => { return Err(\"gRPC code-mode \
      session closed\".to_string()); } result = enforce(operation, \
      runtime_timeout, request) => result, };" };
    { source = "code-mode/src/grpc_session/mod.rs"; line = 196;
      end_line = 196;
      initializer_kind = "macro";
      head_leaf = "info_span";
      pattern_kind = "ident";
      text = "let open_session_span = \
      tracing::info_span!(\"code_mode.grpc.open_session\");" };
    { source = "code-mode/src/grpc_session/mod.rs"; line = 247;
      end_line = 247;
      initializer_kind = "operator";
      head_leaf = "<<";
      pattern_kind = "ident";
      text = "let delay_ms = 50_u64 << (retries - 1);" };
    { source = "code-mode/src/grpc_session/mod.rs"; line = 314;
      end_line = 317;
      initializer_kind = "macro";
      head_leaf = "info_span";
      pattern_kind = "ident";
      text = "let subscribe_span = tracing::info_span!( \
      \"code_mode.grpc.subscribe_to_tool_calls\", session.id = \
      %inner.id, );" };
    { source = "code-mode/src/grpc_session/operations.rs"; line = 90;
      end_line = 95;
      initializer_kind = "macro";
      head_leaf = "info_span";
      pattern_kind = "ident";
      text = "let execute_span = tracing::info_span!( \
      \"code_mode.grpc.execute\", otel.name = \
      \"code_mode.grpc.execute\", execution.id = %execution_id, \
      call_id = %request.tool_call_id, );" };
    { source = "code-mode/src/grpc_session/operations.rs"; line = 261;
      end_line = 279;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let outcome = tokio::select! { biased; _ = response_tx.closed() \
      => return, outcome = deadline::session_request( &self, \
      \"execution outcome\", runtime_timeout, stream.message(), ) => \
      match outcome { Ok(Some(grpc::ExecuteEvent { event: \
      Some(grpc::execute_event::Event::Outcome(outcome)), })) => \
      conversion::runtime_response(outcome), Ok(Some(_)) => { \
      Err(\"gRPC code-mode execution returned an unexpected \
      event\".to_string()) } Ok(None) => Err(\"gRPC code-mode \
      execution omitted its initial outcome\".to_string()), Err(error) \
      => Err(error), }, };" };
    { source = "code-mode/src/grpc_session/reconnect.rs"; line = 200;
      end_line = 206;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let session = tokio::select! { biased; _ = \
      self.shutdown_requested.cancelled() => { return \
      Err(SHUTDOWN_ERROR.into()); } session = \
      self.provider.open_binding(&self.options, \
      self.output_truncation.get().copied()) => session?, };" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 286;
      end_line = 294;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let normalize_temp_path = |path: std::ffi::OsString| { \
      PathUri::from_host_native_path(&path).ok().or_else(|| { if \
      cfg!(unix) { \
      PathUri::from_host_native_path(cwd.as_ref()?.join(path)).ok() } \
      else { None } }) };" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 317;
      end_line = 325;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let normalize_temp_path = |path: std::ffi::OsString| { \
      PathUri::from_host_native_path(&path).ok().or_else(|| { if \
      cfg!(unix) { \
      PathUri::from_host_native_path(cwd.as_ref()?.join(path)).ok() } \
      else { None } }) };" };
    { source = "exec-server-protocol/src/protocol.rs"; line = 329;
      end_line = 330;
      initializer_kind = "macro";
      head_leaf = "cfg";
      pattern_kind = "ident";
      text = "let credential_masking = cfg!(any(target_os = \"linux\", \
      target_os = \"macos\")) && matches!(shell.shell_type, \
      ShellType::Bash | ShellType::Zsh);" };
    { source = "ext/goal/src/accounting.rs"; line = 231;
      end_line = 231;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let interrupted = inner.interrupted_turn_id.as_deref() == \
      Some(turn_id);" };
    { source = "ext/goal/src/accounting.rs"; line = 235;
      end_line = 235;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let automatic = inner.automatic_goal_turn_id.as_deref() == \
      Some(turn_id);" };
    { source = "ext/goal/src/accounting.rs"; line = 238;
      end_line = 238;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let empty = automatic && !turn.has_activity && (turn.empty_final \
      || interrupted);" };
    { source = "ext/goal/src/accounting.rs"; line = 342;
      end_line = 342;
      initializer_kind = "operator";
      head_leaf = "!=";
      pattern_kind = "ident";
      text = "let goal_changed = inner.wall_clock.active_goal_id.as_deref() != \
      Some(goal_id.as_str());" };
    { source = "ext/goal/src/extension.rs"; line = 112;
      end_line = 115;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let tools_visible_for_thread = !matches!( input.session_source, \
      SessionSource::SubAgent(SubAgentSource::Review) );" };
    { source = "ext/goal/src/extension.rs"; line = 116;
      end_line = 117;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let tools_available_for_thread = \
      input.persistent_thread_state_available && \
      tools_visible_for_thread;" };
    { source = "ext/goal/src/extension.rs"; line = 503;
      end_line = 503;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let goal_namespace = input.tool_name.namespace.as_deref() == \
      Some(GOALS_NAMESPACE);" };
    { source = "ext/goal/src/extension.rs"; line = 521;
      end_line = 523;
      initializer_kind = "operator";
      head_leaf = "&&";
      pattern_kind = "ident";
      text = "let should_count_for_goal_progress = \
      tool_attempt_counts_for_goal_progress(input.outcome) && \
      !(goal_namespace && input.tool_name.name == \
      UPDATE_GOAL_TOOL_NAME);" };
    { source = "ext/goal/src/runtime.rs"; line = 375;
      end_line = 377;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let can_stop = active_goal.status == \
      codex_state::ThreadGoalStatus::Active || (active_goal.status == \
      codex_state::ThreadGoalStatus::BudgetLimited && status == \
      codex_state::ThreadGoalStatus::UsageLimited);" };
    { source = "ext/goal/tests/accounting.rs"; line = 99;
      end_line = 102;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let aborted = matches!( interruption, \"abort\" | \"tool after \
      abort\" | \"user after abort\" ) || (interruption == \"mixed\" \
      && turn == 2);" };
    { source = "file-search/src/lib.rs"; line = 299;
      end_line = 299;
      initializer_kind = "operator";
      head_leaf = ">";
      pattern_kind = "ident";
      text = "let matches_truncated = total_match_count > match_count;" };
    { source = "file-search/src/lib.rs"; line = 547;
      end_line = 547;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let cancel_requested = || \
      inner.cancelled.load(Ordering::Relaxed);" };
    { source = "file-search/src/lib.rs"; line = 548;
      end_line = 548;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let shutdown_requested = || \
      inner.shutdown.load(Ordering::Relaxed);" };
    { source = "file-search/src/lib_tests.rs"; line = 61;
      end_line = 73;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let search = |query, limit| { run( query, \
      vec![root.path().to_path_buf()], FileSearchOptions { limit: \
      NonZero::new(limit).unwrap(), ..Default::default() }, None, ) \
      .unwrap() .matches };" };
    { source = "file-search/src/lib_tests.rs"; line = 188;
      end_line = 188;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = Instant::now() + timeout;" };
    { source = "file-search/src/matcher_tests.rs"; line = 44;
      end_line = 52;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let snapshot = |nucleo: &Nucleo<IndexedEntry>, query: &str, \
      matcher: &mut Matcher| { snapshot::Ranking::start(nucleo, query, \
      true)?.advance( &inner, nucleo, query, matcher, \
      Duration::from_secs(5), ) };" };
    { source = "file-search/src/snapshot.rs"; line = 45;
      end_line = 46;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let rank_names = matches!(pattern.atoms.as_slice(), [atom] if \
      atom.kind == AtomKind::Fuzzy && !atom.negative) && \
      !query.contains(['/', '\\\\']);" };
    { source = "file-search/src/snapshot.rs"; line = 80;
      end_line = 80;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = Instant::now() + budget;" };
    { source = "file-search/src/snapshot.rs"; line = 90;
      end_line = 90;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let exact_length = basename.len() == name.needle_text().len();" };
    { source = "file-search/src/snapshot.rs"; line = 198;
      end_line = 198;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let end = start + grapheme.chars().count() as u32;" };
    { source = "file-watcher/src/lib.rs"; line = 302;
      end_line = 302;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = Instant::now() + self.interval;" };
    { source = "file-watcher/src/lib.rs"; line = 952;
      end_line = 952;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let should_notify = now_exists || \
      subscriber_watch_state.last_exists;" };
    { source = "file-watcher/src/lib.rs"; line = 957;
      end_line = 957;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let should_notify = now_exists || \
      subscriber_watch_state.last_exists;" };
    { source = "git-utils/src/baseline_recovery_tests.rs"; line = 61;
      end_line = 61;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let contended = matches!(lock.try_lock(), \
      Err(fs::TryLockError::WouldBlock));" };
    { source = "git-utils/src/baseline_recovery_tests.rs"; line = 69;
      end_line = 74;
      initializer_kind = "macro";
      head_leaf = "select";
      pattern_kind = "ident";
      text = "let completed_while_locked = tokio::select! { _ = &mut reset => \
      Some(\"reset\"), _ = &mut ensure => Some(\"ensure\"), _ = &mut \
      diff => Some(\"diff\"), () = \
      tokio::time::sleep(Duration::from_millis(500)) => None, };" };
    { source = "git-utils/src/info.rs"; line = 87;
      end_line = 93;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (head, repository_url) = tokio::join!( \
      run_git_command_with_timeout( &[\"rev-parse\", \"--revs-only\", \
      \"HEAD\", \"--abbrev-ref\", \"HEAD\"], cwd ), \
      get_git_origin_url(cwd) );" };
    { source = "git-utils/src/info.rs"; line = 1003;
      end_line = 1011;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let run_git = |args: &[&str]| { let status = \
      std::process::Command::new(\"git\") .envs(envs.clone()) \
      .args(args) .current_dir(repo) .status() .expect(\"run Git \
      command\"); assert_eq!(status.code(), Some(0), \"Git command \
      failed: {args:?}\"); };" };
    { source = "git-utils/src/info/remotes.rs"; line = 56;
      end_line = 56;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let deadline = tokio::time::Instant::now() + \
      GIT_COMMAND_TIMEOUT;" };
    { source = "git-utils/src/info/remotes.rs"; line = 159;
      end_line = 159;
      initializer_kind = "macro";
      head_leaf = "pin";
      pattern_kind = "mut-ident";
      text = "let mut resolved = std::pin::pin!(resolved);" };
    { source = "git-utils/src/info/remotes_tests.rs"; line = 32;
      end_line = 35;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let git = |args: &[&str]| { \
      crate::operations::run_git_for_status(root, args, None) \
      .expect(\"configure test repository\") };" };
    { source = "git-utils/src/info/remotes_tests.rs"; line = 51;
      end_line = 51;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let config = |key: &str, value: &str| git(&[\"-C\", \"partial\", \
      \"config\", key, value]);" };
    { source = "git-utils/src/info/remotes_tests.rs"; line = 52;
      end_line = 53;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let add_config = |key: &str, value: &str| git(&[\"-C\", \
      \"partial\", \"config\", \"--add\", key, value]);" };
    { source = "git-utils/src/info/remotes_tests.rs"; line = 54;
      end_line = 62;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let native_fetch_url = |name: &str| { let url = \
      crate::operations::run_git_for_stdout( &repo, [\"ls-remote\", \
      \"--get-url\", \"--\", name], None, ) .expect(\"read Git's \
      effective fetch URL\"); \
      SanitizedGitUrl::try_from(url.as_str()).expect(\"parse native \
      fetch URL\") };" };
    { source = "git-utils/src/info/remotes_tests.rs"; line = 116;
      end_line = 119;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let verbose = || { crate::operations::run_git_for_stdout(&repo, \
      [\"remote\", \"-v\"], None) .expect(\"read installed Git's fetch \
      remotes\") };" };
    { source = "git-utils/src/info/remotes_tests.rs"; line = 137;
      end_line = 144;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let append_raw_config = |bytes: &[u8]| { \
      std::fs::OpenOptions::new() .append(true) \
      .open(repo.join(\".git/config\")) .expect(\"open repository \
      config\") .write_all(bytes) .expect(\"append non-UTF-8 \
      config\"); };" };
    { source = "git-utils/src/status_tests.rs"; line = 167;
      end_line = 170;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "ident";
      text = "let results = tokio::join!( \
      get_worktree_status_in_repo(&first_directory, \
      repository.path()), get_has_changes_in_repo(&second_directory, \
      repository.path()), );" };
    { source = "git-utils/src/status_tests.rs"; line = 276;
      end_line = 289;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (first, second, full) = tokio::join!( \
      share_git_run(change_probe_runs(), root.clone(), || async { \
      tokio::task::yield_now().await; CLEAN_STATUS }), \
      share_git_run(change_probe_runs(), nested, || async { \
      tokio::task::yield_now().await; DIRTY_STATUS }), \
      share_git_status_run(root, || async { \
      tokio::task::yield_now().await; DIRTY_STATUS }), );" };
    { source = "git-utils/src/status_tests.rs"; line = 368;
      end_line = 379;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "ident";
      text = "let results = tokio::join!( share_git_status_run(first_key, move \
      || async move { first_scan_count.fetch_add(1, \
      Ordering::Relaxed); \
      tokio::time::sleep(Duration::from_millis(25)).await; \
      CLEAN_STATUS }), share_git_status_run(second_key, move || async \
      move { second_scan_count.fetch_add(1, Ordering::Relaxed); \
      tokio::time::sleep(Duration::from_millis(25)).await; \
      DIRTY_STATUS }), );" };
    { source = "git-utils/src/trust.rs"; line = 192;
      end_line = 195;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (worktree_gitdir_bytes, commondir_bytes) = tokio::join!( \
      read_metadata_file(fs, &worktree_gitdir_uri), \
      read_metadata_file(fs, &commondir_uri), );" };
    { source = "git-utils/src/trust.rs"; line = 218;
      end_line = 222;
      initializer_kind = "macro";
      head_leaf = "join";
      pattern_kind = "tuple";
      text = "let (registered_checkout, checkout, linked_common_dir) = \
      tokio::join!( fs.canonicalize(&registered_checkout_uri, None), \
      fs.canonicalize(&checkout_uri, None), \
      fs.canonicalize(&linked_common_dir_uri, None), );" };
    { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 229;
      end_line = 229;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "ident";
      text = "let next = index + ch.len_utf8();" };
    { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 353;
      end_line = 353;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "mut-ident";
      text = "let mut index = start + 1;" };
    { source = "shell-command/src/command_safety/powershell_tree_sitter.rs"; line = 371;
      end_line = 371;
      initializer_kind = "operator";
      head_leaf = "+";
      pattern_kind = "mut-ident";
      text = "let mut index = start + 1;" };
    { source = "shell-command/src/parse_command.rs"; line = 2027;
      end_line = 2027;
      initializer_kind = "operator";
      head_leaf = ">";
      pattern_kind = "ident";
      text = "let had_multiple_commands = all_commands.len() > 1;" };
    { source = "shell-command/src/parse_command.rs"; line = 2081;
      end_line = 2084;
      initializer_kind = "operator";
      head_leaf = "||";
      pattern_kind = "ident";
      text = "let had_connectors = had_multiple_commands || script_tokens \
      .iter() .any(|t| t == \"|\" || t == \"&&\" || t == \"||\" || t \
      == \";\");" };
    { source = "shell-command/src/parse_command.rs"; line = 2237;
      end_line = 2240;
      initializer_kind = "macro";
      head_leaf = "matches";
      pattern_kind = "ident";
      text = "let takes_value = matches!( token.as_str(), \"-E\" | \"-e\" | \
      \"-I\" | \"-L\" | \"-n\" | \"-P\" | \"-s\" );" };
    { source = "shell-command/src/shell_snapshot_capture.rs"; line = 385;
      end_line = 390;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let tied = shell_type == ShellType::Zsh && source \
      .split_whitespace() .skip( 1) .take_while(|word| \
      word.starts_with('-')) .any(|flags| flags.contains('T'));" };
    { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 55;
      end_line = 55;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let real_credential_value = |key: &str| \
      restored.get(key).or_else(|| configured.get(key));" };
    { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 102;
      end_line = 147;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let credential_alias_assignment = |value: &str, credential_keys: \
      &[&str]| { let mut remaining = value; let mut assignment = \
      Value::default(); let mut normalized = String::new(); while \
      !remaining.is_empty() { let next_credential = credential_keys \
      .iter() .filter_map(|credential_key| { let dummy = discovered \
      .get(*credential_key) .filter(|dummy| !dummy.is_empty())?; let \
      real = real_credential_value(credential_key)?; let allowed_key = \
      allowed_brokered_keys .iter() .find(|allowed_key| \
      allowed_key.as_str() == *credential_key) .or_else(|| { \
      allowed_brokered_keys.iter().find(|allowed_key| { \
      real_credential_value(allowed_key) == Some(real) }) })?; \
      remaining .find(dummy) .map(|index| (index, \
      allowed_key.as_str(), dummy.as_str())) }) .min_by_key(|(index, \
      _, _)| *index); let Some((index, credential_key, dummy)) = \
      next_credential else { assignment .parts \
      .push(ValuePart::Literal(remaining.to_string())); \
      normalized.push_str(remaining); break; }; if index != 0 { \
      assignment .parts \
      .push(ValuePart::Literal(remaining[..index].to_string())); \
      normalized.push_str(&remaining[..index]); } \
      assignment.parts.push(ValuePart::Credential { key: \
      credential_key.to_string(), }); \
      normalized.push_str(allowed.get(credential_key)?); remaining = \
      &remaining[index + dummy.len()..]; } Some((assignment, \
      normalized)) };" };
    { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 148;
      end_line = 156;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let credential_alias_is_allowed = |credential_keys: &[&str]| { \
      credential_keys.iter().all(|credential_key| { \
      real_credential_value(credential_key).is_some_and(|real| { \
      allowed_brokered_keys .iter() .any(|allowed_key| \
      real_credential_value(allowed_key) == Some(real)) }) }) };" };
    { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 157;
      end_line = 163;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let is_disallowed_credential_alias = |key: &str, \
      virtualize_text: &mut dyn FnMut(&mut String) -> bool| { \
      original.get(key).is_some_and(|value| { let mut virtualized = \
      value.clone(); !virtualize_text(&mut virtualized) }) };" };
    { source = "shell-command/src/shell_snapshot_credentials.rs"; line = 253;
      end_line = 254;
      initializer_kind = "operator";
      head_leaf = "<=";
      pattern_kind = "ident";
      text = "let contains = offset <= start && start + credential.len() <= \
      offset + value.len();" };
    { source = "shell-command/src/shell_snapshot_literals.rs"; line = 265;
      end_line = 265;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let is_alias = declaration.as_deref() == Some(\"alias\");" };
    { source = "shell-command/src/shell_snapshot_literals.rs"; line = 266;
      end_line = 267;
      initializer_kind = "operator";
      head_leaf = "==";
      pattern_kind = "ident";
      text = "let may_initialize_array = shell_type == ShellType::Bash && \
      (node.kind() == \"declaration_command\" || declaration.is_some() \
      && !is_alias);" };
    { source = "shell-command/src/shell_snapshot_literals.rs"; line = 378;
      end_line = 378;
      initializer_kind = "operator";
      head_leaf = ">";
      pattern_kind = "ident";
      text = "let continued = pieces.len() > 1;" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 234;
      end_line = 243;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let run = |script: &str| { Command::new(shell) .args([\"-c\", \
      &format!(\"{setup}\\n{script}\\n:\")]) .env_clear() \
      .env(\"HOME\", dir.path()) .env(\"PATH\", \"/usr/bin:/bin\") \
      .env(\"SHLVL\", \"3\") .output() };" };
    { source = "shell-command/src/shell_snapshot_tests.rs"; line = 256;
      end_line = 262;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let metadata = |environment: &[u8]| { environment .split(|byte| \
      *byte == 0) .filter(|entry| entry.starts_with(b\"PATH=\") || \
      entry.starts_with(b\"SHLVL=\")) .map(<[u8]>::to_vec) \
      .collect::<Vec<_>>() };" };
    { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 34;
      end_line = 50;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let render = |tools: &[ToolDefinition], namespaces: \
      &BTreeMap<String, ToolNamespaceDescription>| { \
      codex_code_mode::build_exec_tool_description_and_definitions( \
      tools, &[], namespaces, \
      codex_code_mode::DEFAULT_EXEC_YIELD_TIME_MS, true, \
      codex_code_mode::ImageDetailVisibility::Visible, \
      codex_code_mode::DeferredToolDiscovery::Catalog, false, \
      codex_code_mode::ToolCatalogFormat::Legacy, \
      codex_code_mode::SchemaComposition::Legacy, None, ) .0 };" };
    { source = "tools/src/json_schema.rs"; line = 28;
      end_line = 28;
      initializer_kind = "closure";
      head_leaf = "closure";
      pattern_kind = "ident";
      text = "let encrypted = |value: &JsonValue| \
      value.as_object().is_some_and(has_encrypted_arguments);" };
  ]
